using System.ComponentModel.DataAnnotations;
using System.Security.Claims;
using System.Text.Json;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace AfterLife.Api;

public sealed class LifeStory
{
    [Key] public required string UserId { get; set; }
    public required string ProtectedContent { get; set; }
    [ConcurrencyCheck] public required string Revision { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public static class LifeStories
{
    // Additive upgrade for existing local installations created with EnsureCreated.
    // No existing account or last-message table is altered or cleared.
    public static Task<int> EnsureSchema(PrivateDb db) => db.Database.ExecuteSqlRawAsync("""
        CREATE TABLE IF NOT EXISTS "LifeStories" (
            "UserId" TEXT NOT NULL CONSTRAINT "PK_LifeStories" PRIMARY KEY,
            "ProtectedContent" TEXT NOT NULL,
            "Revision" TEXT NOT NULL,
            "UpdatedAt" TEXT NOT NULL,
            CONSTRAINT "FK_LifeStories_AspNetUsers_UserId" FOREIGN KEY ("UserId")
                REFERENCES "AspNetUsers" ("Id") ON DELETE CASCADE
        );
        """);

    public static void MapLifeStories(this RouteGroupBuilder group)
    {
        group.MapGet("/story", async (ClaimsPrincipal principal, PrivateDb db, IDataProtectionProvider protection) =>
        {
            var id = principal.FindFirstValue(ClaimTypes.NameIdentifier)!;
            var saved = await db.LifeStories.AsNoTracking().SingleOrDefaultAsync(story => story.UserId == id);
            if (saved is null) return Results.Ok(new { message = (object?)null });
            var content = JsonSerializer.Deserialize<MessageContent>(protection.CreateProtector("LifeStory", id).Unprotect(saved.ProtectedContent))!;
            return Results.Ok(new { message = new { content.Title, content.Body, saved.Revision, saved.UpdatedAt } });
        }).RequireAuthorization();
        group.MapPut("/story", async (MessageInput input, ClaimsPrincipal principal, PrivateDb db, IDataProtectionProvider protection) =>
        {
            if (string.IsNullOrWhiteSpace(input.Title) || input.Title.Length > 120 || string.IsNullOrWhiteSpace(input.Body) || input.Body.Length > 10000)
                return Results.BadRequest(new { message = "Preenche o título (até 120 caracteres) e a história (até 10 000 caracteres)." });
            var id = principal.FindFirstValue(ClaimTypes.NameIdentifier)!;
            var saved = await db.LifeStories.SingleOrDefaultAsync(story => story.UserId == id);
            if (saved?.Revision != input.Revision) return Results.Conflict(new { message = "A história foi alterada noutra janela. Reabre a versão guardada antes de voltar a editar." });
            var revision = Guid.NewGuid().ToString("N");
            var content = protection.CreateProtector("LifeStory", id).Protect(JsonSerializer.Serialize(new MessageContent(input.Title.Trim(), input.Body.Trim())));
            if (saved is null)
            {
                saved = new LifeStory { UserId = id, ProtectedContent = content, Revision = revision, UpdatedAt = DateTime.UtcNow };
                db.LifeStories.Add(saved);
            }
            else { saved.ProtectedContent = content; saved.Revision = revision; saved.UpdatedAt = DateTime.UtcNow; }
            try { await db.SaveChangesAsync(); }
            catch (DbUpdateException) { return Results.Conflict(new { message = "Não foi possível guardar esta versão. Reabre a história guardada e tenta novamente." }); }
            return Results.Ok(new { revision, saved.UpdatedAt });
        }).RequireAuthorization();
    }
}
