'use strict';
const http = require('node:http');
const { readFile } = require('node:fs/promises');
const { extname, join } = require('node:path');

const types = { '.html':'text/html; charset=utf-8', '.webp':'image/webp',
  '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8' };
const files = new Set(['/index.html','/style.css','/game.js','/ui.js','/dist/orc-inc.html']);
const port = Number(process.env.PORT || 3000);

http.createServer(async (request,response) => {
  const path = request.url.split('?')[0];
  const route = path === '/' ? '/index.html' : path;
  if (!files.has(route) && !/^\/art\/\w+\.webp$/.test(route)) {
    response.writeHead(404).end();
    return;
  }
  try {
    const data = await readFile(join(__dirname,route));
    response.writeHead(200, {'Content-Type':types[extname(route)], 'Cache-Control':'no-store'});
    response.end(data);
  } catch {
    response.writeHead(404).end();
  }
}).listen(port,'0.0.0.0',()=>console.log('오크 주식회사 · port',port));
