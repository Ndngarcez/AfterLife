using System.ComponentModel.DataAnnotations;
using System.Security.Claims;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.RegularExpressions;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.RateLimiting;

namespace AfterLife.Api;

public sealed class PrivateDb(DbContextOptions<PrivateDb> options) : IdentityDbContext<IdentityUser>(options)
{
    public DbSet<PrivateMessage> Messages => Set<PrivateMessage>();
    public DbSet<LifeStory> LifeStories => Set<LifeStory>();
    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);
        builder.Entity<PrivateMessage>().HasOne<IdentityUser>().WithMany()
            .HasForeignKey(m => m.UserId).OnDelete(DeleteBehavior.Cascade);
        builder.Entity<LifeStory>().HasOne<IdentityUser>().WithMany()
            .HasForeignKey(m => m.UserId).OnDelete(DeleteBehavior.Cascade);
    }
}

public sealed class PrivateMessage
{
    [Key] public required string UserId { get; set; }
    public required string ProtectedContent { get; set; }
    [ConcurrencyCheck] public required string Revision { get; set; }
    public DateTime UpdatedAt { get; set; }
}

[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public record Credentials(string? Username, string? Password);
[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public record MessageInput(string? Title, string? Body, string? Revision);
public record MessageContent(string Title, string Body);

public static class PrivateMessages
{
    public static void AddPrivateMessages(this WebApplicationBuilder builder)
    {
        // This first private installation is deliberately restricted to the local computer.
        if (!builder.Environment.IsDevelopment())
            throw new InvalidOperationException("Private messages currently require the local Development environment. Hosting is not configured.");
        var directory = builder.Configuration["AFTERLIFE_DATA_DIR"]
            ?? Path.Combine(builder.Environment.ContentRootPath, ".local", "private");
        Directory.CreateDirectory(directory);
        builder.Services.AddDbContext<PrivateDb>(options => options.UseSqlite(
            new Microsoft.Data.Sqlite.SqliteConnectionStringBuilder { DataSource = Path.Combine(directory, "afterlife.db") }.ToString()));
        var protection = builder.Services.AddDataProtection().SetApplicationName("AfterLife.Local")
            .PersistKeysToFileSystem(new DirectoryInfo(Path.Combine(directory, "keys")));
        if (OperatingSystem.IsWindows()) protection.ProtectKeysWithDpapi();
        builder.Services.AddAuthentication(IdentityConstants.ApplicationScheme).AddIdentityCookies();
        builder.Services.AddIdentityCore<IdentityUser>(options =>
        {
            options.Password.RequiredLength = 12;
            options.Password.RequireNonAlphanumeric = false;
            options.Lockout.MaxFailedAccessAttempts = 5;
            options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
        }).AddEntityFrameworkStores<PrivateDb>().AddSignInManager().AddDefaultTokenProviders();
        builder.Services.ConfigureApplicationCookie(options =>
        {
            options.Cookie.Name = "AfterLife.Session";
            options.Cookie.HttpOnly = true;
            options.Cookie.SameSite = SameSiteMode.Strict;
            options.Cookie.SecurePolicy = CookieSecurePolicy.SameAsRequest;
            options.ExpireTimeSpan = TimeSpan.FromMinutes(30);
            options.SlidingExpiration = true;
            options.Events.OnRedirectToLogin = ctx => { ctx.Response.StatusCode = 401; return Task.CompletedTask; };
            options.Events.OnRedirectToAccessDenied = ctx => { ctx.Response.StatusCode = 403; return Task.CompletedTask; };
        });
        builder.Services.AddAuthorization();
        builder.Services.AddAntiforgery(options =>
        {
            options.HeaderName = "X-CSRF-TOKEN";
            options.Cookie.Name = "AfterLife.Csrf";
            options.Cookie.SameSite = SameSiteMode.Strict;
        });
        builder.Services.AddRateLimiter(options =>
        {
            options.RejectionStatusCode = 429;
            options.AddFixedWindowLimiter("private-auth", limiter =>
            {
                limiter.PermitLimit = 30;
                limiter.Window = TimeSpan.FromMinutes(1);
                limiter.QueueLimit = 0;
            });
        });
        builder.WebHost.ConfigureKestrel(options => options.Limits.MaxRequestBodySize = 64 * 1024);
    }

    public static async Task MapPrivateMessages(this WebApplication app)
    {
        using (var scope = app.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<PrivateDb>();
            await db.Database.EnsureCreatedAsync();
            await LifeStories.EnsureSchema(db);
        }
        app.UseAuthentication();
        app.UseAuthorization();
        app.UseRateLimiter();
        app.Use(async (context, next) =>
        {
            if (context.Request.Path.StartsWithSegments("/api/private"))
            {
                context.Response.Headers.CacheControl = "no-store";
                context.Response.Headers.Pragma = "no-cache";
                if (context.Connection.RemoteIpAddress is not { } address || !System.Net.IPAddress.IsLoopback(address)
                    || context.Request.Host.Host is not ("localhost" or "127.0.0.1" or "[::1]"))
                { context.Response.StatusCode = 403; return; }
                if (context.Request.Method is not ("GET" or "HEAD" or "OPTIONS"))
                {
                    try { await context.RequestServices.GetRequiredService<IAntiforgery>().ValidateRequestAsync(context); }
                    catch (AntiforgeryValidationException) { context.Response.StatusCode = 400; return; }
                }
            }
            await next(context);
        });
        var group = app.MapGroup("/api/private");
        group.MapLifeStories();
        group.MapGet("/session", (HttpContext ctx, IAntiforgery csrf) => Results.Ok(new
        {
            username = ctx.User.Identity?.IsAuthenticated == true ? ctx.User.Identity.Name : null,
            requestToken = csrf.GetAndStoreTokens(ctx).RequestToken
        }));
        group.MapPost("/register", async (Credentials input, UserManager<IdentityUser> users) =>
        {
            if (!ValidCredentials(input)) return Results.BadRequest(new { message = "Usa um nome de 3 a 40 caracteres (letras sem acentos, números, ponto, hífen ou sublinhado) e uma palavra-passe de 12 a 128 caracteres, com maiúscula, minúscula e número." });
            var result = await users.CreateAsync(new IdentityUser(input.Username!.Trim()), input.Password!);
            return result.Succeeded ? Results.Ok() : Results.BadRequest(new { message = "Não foi possível criar a conta. Verifica os requisitos ou escolhe outro nome de utilizador." });
        }).RequireRateLimiting("private-auth");
        group.MapPost("/login", async (Credentials input, SignInManager<IdentityUser> signIn) =>
        {
            if (!ValidCredentials(input)) return Results.Unauthorized();
            var result = await signIn.PasswordSignInAsync(input.Username!.Trim(), input.Password!, false, true);
            return result.Succeeded ? Results.Ok() : Results.Unauthorized();
        }).RequireRateLimiting("private-auth");
        group.MapPost("/logout", async (SignInManager<IdentityUser> signIn) =>
        {
            await signIn.SignOutAsync();
            return Results.Ok();
        }).RequireAuthorization();
        group.MapGet("/message", async (ClaimsPrincipal principal, PrivateDb db, IDataProtectionProvider protection) =>
        {
            var id = principal.FindFirstValue(ClaimTypes.NameIdentifier)!;
            var saved = await db.Messages.AsNoTracking().SingleOrDefaultAsync(m => m.UserId == id);
            if (saved is null) return Results.Ok(new { message = (object?)null });
            var content = JsonSerializer.Deserialize<MessageContent>(protection.CreateProtector("PrivateMessage", id).Unprotect(saved.ProtectedContent))!;
            return Results.Ok(new { message = new { content.Title, content.Body, saved.Revision, saved.UpdatedAt } });
        }).RequireAuthorization();
        group.MapPut("/message", async (MessageInput input, ClaimsPrincipal principal, PrivateDb db, IDataProtectionProvider protection) =>
        {
            if (string.IsNullOrWhiteSpace(input.Title) || input.Title.Length > 120 || string.IsNullOrWhiteSpace(input.Body) || input.Body.Length > 10000)
                return Results.BadRequest(new { message = "Preenche o título (até 120 caracteres) e a mensagem (até 10 000 caracteres)." });
            var id = principal.FindFirstValue(ClaimTypes.NameIdentifier)!;
            var saved = await db.Messages.SingleOrDefaultAsync(m => m.UserId == id);
            if (saved?.Revision != input.Revision) return Results.Conflict(new { message = "A mensagem foi alterada noutra janela. Reabre a versão guardada antes de voltar a editar." });
            var revision = Guid.NewGuid().ToString("N");
            var protectedContent = protection.CreateProtector("PrivateMessage", id).Protect(JsonSerializer.Serialize(new MessageContent(input.Title.Trim(), input.Body.Trim())));
            if (saved is null)
            {
                saved = new PrivateMessage { UserId = id, ProtectedContent = protectedContent, Revision = revision, UpdatedAt = DateTime.UtcNow };
                db.Messages.Add(saved);
            }
            else { saved.ProtectedContent = protectedContent; saved.Revision = revision; saved.UpdatedAt = DateTime.UtcNow; }
            try { await db.SaveChangesAsync(); }
            catch (DbUpdateException) { return Results.Conflict(new { message = "Não foi possível guardar esta versão. Reabre a mensagem guardada e tenta novamente." }); }
            return Results.Ok(new { revision, saved.UpdatedAt });
        }).RequireAuthorization();
    }

    private static bool ValidCredentials(Credentials input) => input.Username is not null
        && Regex.IsMatch(input.Username.Trim(), @"\A[a-zA-Z0-9._-]{3,40}\z")
        && input.Password is { Length: >= 12 and <= 128 };
}
