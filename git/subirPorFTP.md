# Github Actions - Subir archivos por FTP

# Requerimientos

- Repositorio de github
- Cuenta FTP destino

# Proceso

## Crear en Github Actions o en codigo el main.yml

> main por lo que es la rama a usar

```yml
name: Deploy to FTP

on:
  push:
    branches:
      - main

jobs:
  deploy:
    runs-on: ubuntu-latest

    steps:
      - uses: actions/checkout@v4

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 22

      - name: Install dependencies
        run: npm install

      - name: Build
        run: npm run build
        env:
          PROJECT_SECRET: ${{ secrets.PROJECT_SECRET }}

      - name: Upload with FTP
        uses: SamKirkland/FTP-Deploy-Action@v4.3.4
        with:
          server: ${{ secrets.FTP_SERVER }}
          username: ${{ secrets.FTP_USERNAME }}
          password: ${{ secrets.FTP_PASSWORD }}
          local-dir: dist/
          server-dir: ${{ secrets.FTP_REMOTE_DIR }}

```

Para configurar manualmente desde el codigo

> /.github/workflow/main.yml

## Configurar los secrets

- Entrar en Settings
- Security
- Actions
- Agregar secrects uno a uno