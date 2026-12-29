# Baut den Elio-Sync-Server aus dem Upstream-Repo localtonet/elio.
ARG ELIO_REF=main
FROM --platform=$BUILDPLATFORM alpine/git AS src
ARG ELIO_REF
RUN git clone --depth 1 --branch ${ELIO_REF} https://github.com/localtonet/elio /elio

FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0 AS build
ARG TARGETARCH
WORKDIR /src
COPY --from=src /elio/Directory.Build.props /elio/Directory.Packages.props ./
COPY --from=src /elio/server/Elio.SyncServer/ server/Elio.SyncServer/
RUN dotnet publish server/Elio.SyncServer/Elio.SyncServer.csproj -c Release -a $TARGETARCH --self-contained false -o /app

FROM mcr.microsoft.com/dotnet/aspnet:10.0
ARG ELIO_SHA=unknown
LABEL org.opencontainers.image.source=https://github.com/jbkunama1/hAI.ELIOSync \
      org.opencontainers.image.description="Elio Sync Server" \
      elio.upstream.sha=${ELIO_SHA}
RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app .
ENV Urls=http://+:8080 Sync__Database=/data/sync.db
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 755 /usr/local/bin/entrypoint.sh && mkdir /data && chown app:app /data
VOLUME /data
EXPOSE 8080
HEALTHCHECK --interval=5m --timeout=5s --start-period=30s --start-interval=5s --retries=3 CMD curl -fsS http://localhost:8080/healthz || exit 1
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
