import {createRequire} from 'module';const pw=createRequire(import.meta.url)('/opt/npm-tools/node_modules/playwright');
const b=await pw.chromium.launch(),p=await b.newPage({viewport:{width:1024,height:1024}});
await p.setContent('<body style="margin:0;background:#000"><svg width="1024" height="1024" viewBox="0 0 64 64"><path d="M12.5 43C18 9 30 9 32 32s14 22 18.5-5" fill="none" stroke="#fff" stroke-width="5.6" stroke-linecap="round"/><circle cx="50.5" cy="25.5" r="4.3" fill="#000" stroke="#fff" stroke-width="2.4"/></svg>');
await p.screenshot({path:'icon.png'});await b.close();
