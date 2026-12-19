const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const workspace = path.resolve(__dirname, '..');
const source = process.argv[2];
if (!source) throw new Error('Pass the original HTML path as the first argument.');
const html = fs.readFileSync(source, 'utf8');
const match = html.match(/let products\s*=\s*(\[[\s\S]*?\]);\s*let orders/);
if (!match) throw new Error('Could not find the source product array.');
const products = vm.runInNewContext(`(${match[1]})`, Object.create(null), {timeout:1000});
const imageDirectory = path.join(workspace, 'public', 'images');
fs.mkdirSync(imageDirectory, {recursive:true});
const clean = products.map(product => {
  let image = product.image || '';
  const embedded = image.match(/^data:image\/(png|jpeg|webp);base64,([a-z0-9+/=]+)$/i);
  if (embedded) {
    const extension = embedded[1].toLowerCase() === 'jpeg' ? 'jpg' : embedded[1].toLowerCase();
    const filename = `${String(product.sku).replace(/[^a-z0-9_-]/gi, '_')}.${extension}`;
    const target = path.resolve(imageDirectory, filename);
    if (!target.startsWith(imageDirectory + path.sep)) throw new Error('Unsafe product image name.');
    fs.writeFileSync(target, Buffer.from(embedded[2], 'base64'));
    image = `/images/${filename}`;
  }
  return {
    sku:String(product.sku), name:String(product.name), brand:String(product.brand),
    storage:String(product.storage || ''), color:String(product.color || ''), colors:Array.isArray(product.colors) ? product.colors.map(String) : [],
    price:Number(product.price), stock:Math.max(0,Number(product.stock)||0), screen:String(product.screen||''),
    cpu:String(product.cpu||''), ram:String(product.ram||''), battery:String(product.battery||''), image,
    description:String(product.description||'')
  };
});
fs.mkdirSync(path.join(workspace,'database','seeders','data'),{recursive:true});
fs.writeFileSync(path.join(workspace,'database','seeders','data','products.json'), JSON.stringify(clean,null,2)+'\n');
process.stdout.write(`Imported ${clean.length} products. Embedded images copied into public/images.\n`);
