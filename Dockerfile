# Multi-stage Dockerfile for .NET 8 ASP.NET Core API

# Base image for build
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src

# Copy csproj and restore as distinct layers
COPY Demo.API.csproj ./
RUN dotnet restore "Demo.API.csproj"

# Copy everything and build
COPY . .
RUN dotnet publish "Demo.API.csproj" -c Release -o /app/publish --no-restore

# Final runtime image
FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS final
WORKDIR /app
EXPOSE 8080

# Copy published output
COPY --from=build /app/publish .

# Configure ASP.NET Core to listen on 8080
ENV ASPNETCORE_URLS="http://0.0.0.0:8080"

# Default environment
ENV DOTNET_EnableDiagnostics=0

ENTRYPOINT ["dotnet", "Demo.API.dll"]