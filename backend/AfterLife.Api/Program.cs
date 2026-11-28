var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

// Este endpoint confirma apenas que a API responde, sem consultar o MySQL.
app.MapGet("/health", () => Results.Ok(new
{
    status = "ok",
    service = "AfterLife.Api"
}));

app.Run();
