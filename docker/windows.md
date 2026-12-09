# Maquina virtual de windows en docker

## Requerimientos

- Docker

## Proceso

```terminal

docker run -it --rm \
  --name windows-xp \
  -e VERSION="xp" \
  -e USERNAME="lui2mi" \
  -e PASSWORD="qweqwe" \
  -e LANGUAGE="Spanish" \
  -e REGION="es-CO" \
  -e KEYBOARD="es-419" \
  -e AUDIO="N" \
  -e DISPLAY="web" \
  -v "$(pwd):/storage" \
  --device=/dev/kvm \
  --device=/dev/net/tun \
  --cap-add NET_ADMIN \
  -p 8006:8006 \
  --stop-timeout 120 \
  dockurr/windows
```

---
[Documentacion](https://hub.docker.com/r/dockurr/windows)