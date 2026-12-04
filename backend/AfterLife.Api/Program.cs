using AfterLife.Api;

var builder = WebApplication.CreateBuilder(args);
builder.AddPrivateMessages();
var app = builder.Build();
await app.MapPrivateMessages();
var demoMemories = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(
    File.ReadAllText(Path.Combine(app.Environment.ContentRootPath, "Data", "demo-memories.json")));
var demoMemoriesById = demoMemories.EnumerateArray()
    .ToDictionary(memory => memory.GetProperty("id").GetInt32());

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
app.MapGet("/api/demo/memories/{id:int}", (int id) =>
    demoMemoriesById.TryGetValue(id, out var memory)
        ? Results.Json(memory)
        : Results.Problem(
            statusCode: StatusCodes.Status404NotFound,
            title: "Memória de exemplo não encontrada",
            detail: "Não existe uma memória de demonstração com este identificador."));

app.Run();
