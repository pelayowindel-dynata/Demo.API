# Docker Guide for Demo.API

This guide explains how to build and run the `Demo.API` ASP.NET Core 8 Web API using Docker without Docker Compose.

## 1. Overview

The provided `Dockerfile` is a multi-stage build:

- `sdk` image: restores and publishes the app
- `aspnet` runtime image: contains only published output

It sets `EXPOSE 8080` and `ASPNETCORE_URLS=http://0.0.0.0:8080`, so inside the container the application listens on port 8080 (HTTP only).

## 2. Prerequisites

- Docker Desktop installed and running
- (Optional) .NET 8 SDK if you also run locally outside Docker
- PowerShell (commands below are written for Windows PowerShell)

## 3. Build the Image

From the project root containing the `Dockerfile`:

```powershell
docker build -t demo.api:latest .
```

You can change the tag (e.g., `demo.api:v1`) as needed.

## 4. Run the Container (HTTP Only)

Because the container listens on port 8080 internally, map a host port to 8080.

### Option A: Use same host port 8080

```powershell
docker run --name demo-api -p 8080:8080 -d demo.api:latest
```

Access Swagger: `http://localhost:8080/swagger`

### Option B: Match local dev HTTP port (5206)

```powershell
docker run --name demo-api -p 5206:8080 -d demo.api:latest
```

Access Swagger: `http://localhost:5206/swagger`

### Option C: Override internal port dynamically

You can override `ASPNETCORE_URLS` at runtime if you want container to listen on a different internal port:

```powershell
docker run --name demo-api -e ASPNETCORE_URLS="http://0.0.0.0:5000" -p 5000:5000 -d demo.api:latest
```

## 5. View Logs & Diagnose

```powershell
docker logs -f demo-api   # Follow logs
# Single snapshot
docker logs demo-api
```

## 6. Exec Into the Running Container

```powershell
docker exec -it demo-api /bin/sh
```

Useful to inspect files under `/app`.

## 7. Rebuild After Code Changes

If you change code locally, rebuild:

```powershell
docker stop demo-api; docker rm demo-api

docker build -t demo.api:latest .

docker run --name demo-api -p 5206:8080 -d demo.api:latest
```

## 8. Clean Up

```powershell
docker stop demo-api; docker rm demo-api
# Remove image (optional)
docker rmi demo.api:latest
```

## 9. Adding HTTPS (Optional)

Currently the container is HTTP-only. To enable HTTPS you need:

1. A certificate (PFX file) accessible to the container.
2. Kestrel configuration (via environment variables or `appsettings.json`).
3. Port mapping for 443 (or your chosen HTTPS port).

### Sample Steps (Development Scenario)

Generate a dev cert (on host):

```powershell
dotnet dev-certs https --export-path .\devcert.pfx --password "Pass@word1"
```

Run container mounting cert:

```powershell
docker run --name demo-api-https ^
  -p 7165:443 ^
  -v "${PWD}\devcert.pfx:/https/devcert.pfx" ^
  -e ASPNETCORE_URLS="https://0.0.0.0:443;http://0.0.0.0:8080" ^
  -e ASPNETCORE_Kestrel__Certificates__Default__Password="Pass@word1" ^
  -e ASPNETCORE_Kestrel__Certificates__Default__Path="/https/devcert.pfx" ^
  -d demo.api:latest
```

Access: `https://localhost:7165/swagger`

(Replace the caret `^` with backticks or put on one line if preferred. For pure PowerShell one-line use `;` separators.)

## 10. Environment Variables

Common overrides:

- `ASPNETCORE_ENVIRONMENT` (e.g., Development, Staging, Production)
- `ASPNETCORE_URLS` (override listening addresses)

Example:

```powershell
docker run --name demo-api -e ASPNETCORE_ENVIRONMENT=Production -p 5206:8080 -d demo.api:latest
```

## 11. Multi-Stage Dockerfile Explanation

- `dotnet restore` layer caches dependencies until `.csproj` changes.
- Publish outputs trimmed to `/app/publish` (Release config).
- Runtime image is smaller and excludes SDK tooling.

## 12. Troubleshooting


| Issue               | Cause                             | Fix                                                                   |
| ------------------- | --------------------------------- | --------------------------------------------------------------------- |
| 404 on`/swagger`    | Swagger not enabled in Production | Ensure`Swagger` added conditionally or set environment to Development |
| Cannot bind port    | Port already in use               | Choose another host port (e.g.,`-p 5207:8080`)                        |
| HTTPS fails         | Missing cert config               | Provide PFX and Kestrel settings as shown                             |
| Changes not visible | Old container running             | Stop/remove container, rebuild image                                  |

## 13. Quick Copy/Paste Bundle

```powershell
# Build
docker build -t demo.api:latest .
# Run (HTTP on host 5206)
docker run --name demo-api -p 5206:8080 -d demo.api:latest
# Logs
docker logs -f demo-api
# Cleanup
docker stop demo-api; docker rm demo-api
```

## 14. Next Steps

- Add a health endpoint and (optional) Docker `HEALTHCHECK`.
- Configure production logging (e.g., Serilog) and mount external config.
- Push image to a registry (Docker Hub / Azure Container Registry).
