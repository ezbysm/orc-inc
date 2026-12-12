// Bundle a portable offline copy using only the Node standard library.
const fs = require('node:fs');
const read = path => fs.readFileSync(path, 'utf8');
const css = read('style.css').replace(/url\((art\/\w+\.webp)\)/g,
  (_, file) => 'url(data:image/webp;base64,' + fs.readFileSync(file).toString('base64') + ')');
const html = read('index.html')
  .replace('<link rel="stylesheet" href="style.css">', () => '<style>' + css + '</style>')
  .replace(/<script src="(\w+\.js)"><\/script>/g, (_, file) => '<script>' + read(file) + '</script>');
fs.mkdirSync('dist', {recursive:true});
fs.writeFileSync('dist/orc-inc.html', html);
console.log('dist/orc-inc.html', Buffer.byteLength(html), 'bytes');
