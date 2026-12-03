var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

// Este endpoint confirma apenas que a API responde, sem consultar o MySQL.
static IResult Health() => Results.Ok(new
{
    status = "ok",
    service = "AfterLife.Api"
});

app.MapGet("/health", Health);
app.MapGet("/api/health", Health);

app.Run();
