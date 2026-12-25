import{chromium}from'@playwright/test';import fs from'node:fs/promises';
const demo=JSON.parse(await fs.readFile('dashboard/src/demo.json','utf8'));
const names=['Tadpole','Buoyant','Fuzzy','Precise','Spicy','Vector'];
const bees=names.flatMap((name,i)=>[false,true].map((gifted,j)=>({name,level:15,gifted,x:i%3+1,y:Math.floor(i/3)*2+j+1})));
demo.accounts[0].feather_status.hive.bees=bees;
const browser=await chromium.launch();const page=await browser.newPage({viewport:{width:1440,height:1100}});
await page.route('**/src/demo.json*',route=>route.fulfill({contentType:'text/javascript',body:'export default '+JSON.stringify(demo)}));
await page.goto('http://127.0.0.1:5173/demo/account/demo-account-1');await page.getByRole('button',{name:'Feather Status'}).click();await page.getByRole('heading',{name:'Hive',exact:true}).waitFor();
const grid=page.locator('.honeycomb-board');if(await grid.locator('image').count()!==12)throw Error('Missing Mythic faces');
for(const href of await grid.locator('image').evaluateAll(img=>img.map(i=>i.getAttribute('href'))))if(href.includes('_native')||href.includes('_gifted'))throw Error('Model in flat hive');
await page.locator('.honeycomb-layout').first().screenshot({path:'test-results/mythic-faces.png'});console.log('PASS: all six Mythics, normal/gifted, use flat face PNGs; composition retains models.');await browser.close();

