# Rabbithole MCP server — docker balenie

Image pre **MCP server** (agent cesta): stdio proces, ktorý si Claude Code
spúšťa ako child; pri session otvára canvas HTTP server a ukladá holes do
`/data`. Toto je iná aplikácia než statická web appka v `../web/`.

## Build (z koreňa repa)

```bash
docker build -f docker/mcp/Dockerfile -t rabbithole-mcp .
```

`Dockerfile.dockerignore` musí ležať vedľa Dockerfile (BuildKit per-Dockerfile
ignore) — na rozdiel od web buildu vylučuje `website/` aj `test/`.

## Lokálny beh cez Claude Code (stdio)

`.mcp.json`:

```json
{
  "mcpServers": {
    "rabbithole": {
      "command": "docker",
      "args": [
        "run", "-i", "--rm",
        "--network", "host",
        "-v", "rabbithole-data:/data",
        "rabbithole-mcp"
      ],
      "timeout": 3600000
    }
  }
}
```

Poznámky: `-i` drží stdin (stdio MCP), `--network host` sprístupní canvas na
`127.0.0.1:<port>` z hostu — **len Linux**; na Docker Desktop (Windows/Mac)
canvas z kontajnera nie je dosiahnuteľný a image slúži len ako distribučný
formát. Volume drží uložené holes.

## Cluster

Pre aktuálny smer nasadenia (web appka z `../web/` + rabbithole-gateway modul
v claude-code-chat, plán `tasks/12-rabbithole-gateway/`) tento image na clusteri
netreba — MCP server má zmysel lokálne pri agent ceste. Priame hostovanie MCP
servera na clusteri by vyžadovalo stdio→HTTP most (napr. supergateway) a úpravy
transportu (canvas binduje `127.0.0.1:<náhodný port>` a URL sa agentovi nevracia).
