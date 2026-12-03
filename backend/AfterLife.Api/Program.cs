var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();
var demoMemories = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(
    File.ReadAllText(Path.Combine(app.Environment.ContentRootPath, "Data", "demo-memories.json")));

// Este endpoint confirma apenas que a API responde, sem consultar o MySQL.
static IResult Health() => Results.Ok(new
{
    status = "ok",
    service = "AfterLife.Api"
});

app.MapGet("/health", Health);
app.MapGet("/api/health", Health);
// Apenas conteúdo fictício; não lê dados pessoais nem consulta o MySQL.
app.MapGet("/api/demo/memories", () => Results.Json(demoMemories));

app.Run();
