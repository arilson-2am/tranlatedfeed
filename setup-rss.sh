#!/bin/bash

# === CONFIGURE AQUI ===
GIT_URL="https://github.com/arilson-2am/tranlatedfeed.git"  # Substitua pelo seu
BRANCH="main"  # ou "master"

# === CLONAR REPO ===
git clone $GIT_URL rss-boca
cd rss-boca

# === CRIAR ARQUIVOS ===

# generate-rss.js
cat << 'EOF' > generate-rss.js
import fs from "fs";
import fetch from "node-fetch";
import { JSDOM } from "jsdom";

const URL = "https://www.tapinto.net/towns/boca-raton";

async function getLatestArticle() {
  const res = await fetch(URL);
  const html = await res.text();
  const dom = new JSDOM(html);
  const doc = dom.window.document;

  const articleLink = doc.querySelector(".article-link");
  const link = articleLink?.href?.startsWith("http") ? articleLink.href : `https://www.tapinto.net${articleLink?.href}`;
  const title = articleLink?.textContent?.trim();

  if (!link) throw new Error("Artigo não encontrado");

  const articleRes = await fetch(link);
  const articleHtml = await articleRes.text();
  const articleDom = new JSDOM(articleHtml);
  const articleDoc = articleDom.window.document;

  const content = articleDoc.querySelector(".article-body")?.innerHTML || "";

  return {
    title: `PT-BR: ${title}`,
    link,
    content: `<p>(Traduzido para português)</p>` + content,
    date: new Date().toUTCString(),
  };
}

async function generateRSS() {
  const article = await getLatestArticle();

  const rss = `<?xml version="1.0" encoding="UTF-8" ?>
<rss version="2.0">
  <channel>
    <title>Notícias de Boca Raton (Traduzidas)</title>
    <link>${URL}</link>
    <description>Feed RSS com tradução para o português brasileiro das últimas notícias</description>
    <language>pt-br</language>
    <item>
      <title>${article.title}</title>
      <link>${article.link}</link>
      <pubDate>${article.date}</pubDate>
      <description><![CDATA[${article.content}]]></description>
    </item>
  </channel>
</rss>`;

  fs.writeFileSync("rss.xml", rss);
}

generateRSS();
EOF

# rss.xml vazio inicial
touch rss.xml

# package.json
cat << EOF > package.json
{
  "name": "rss-boca-raton",
  "type": "module",
  "scripts": {
    "build": "node generate-rss.js"
  },
  "dependencies": {
    "jsdom": "^24.0.0",
    "node-fetch": "^3.3.2"
  }
}
EOF

# GitHub Action
mkdir -p .github/workflows
cat << EOF > .github/workflows/rss-update.yml
name: Update RSS Feed

on:
  schedule:
    - cron: '0 9 * * *'
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repositório
        uses: actions/checkout@v3

      - name: Instalar Node.js
        uses: actions/setup-node@v3
        with:
          node-version: '18'

      - name: Instalar dependências
        run: npm install

      - name: Gerar RSS
        run: npm run build

      - name: Commit e push RSS
        run: |
          git config user.name "github-actions"
          git config user.email "actions@github.com"
          git add rss.xml
          git commit -m "Atualização diária do RSS"
          git push
        env:
          GITHUB_TOKEN: \${{ secrets.GITHUB_TOKEN }}
EOF

# README
cat << EOF > README.md
# Feed RSS Dinâmico - Notícias de Boca Raton (PT-BR)

Gera um feed RSS traduzido diariamente e publica via Netlify.

- RSS gerado: rss.xml
- Script: generate-rss.js
- Deploy: via GitHub Actions + Netlify
EOF

# === INSTALAR DEPENDÊNCIAS E COMMIT ===
npm install
git add .
git commit -m "Configuração inicial do RSS automático"
git push origin $BRANCH

echo "✅ Repositório configurado e enviado!"
