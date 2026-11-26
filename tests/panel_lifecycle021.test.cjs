const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const {body,translate}=require('./mql-host.cjs');
const c={ui_backdrop:{Destroy:()=>{c.destroyed++}},ui_cards:[],ui_surface:{Destroy:()=>{c.destroyed++}},destroyed:0,UI_PREFIX:'PANEL_',ObjectsDeleteAll:()=>{},ArrayResize:(a,n)=>a.length=n};
vm.createContext(c);vm.runInContext('function UIDestroy()'+translate(body('UIDestroy')),c);
for(let i=0;i<100;i++){
 Object.assign(c,{ui_surface_w:570,ui_surface_h:900,ui_rebuild_surface:false,g_editing:'field',g_rendering:true,g_chart_mouse_down:true,ui_hover:true,ui_nodes:[{}]});
 c.UIDestroy();
 assert.equal(c.ui_surface_w,0);assert.equal(c.ui_surface_h,0);assert(c.ui_rebuild_surface);
 assert.equal(c.g_editing,'');assert.equal(c.g_rendering,false);assert.equal(c.g_chart_mouse_down,false);assert.equal(c.ui_nodes.length,0);
}
const r={passed:1,failed:0,case:'100 panel teardown cycles invalidate the retained surface and input state for recreation'};
fs.writeFileSync(path.join(__dirname,'panel_lifecycle021-results.json'),JSON.stringify(r,null,2));console.log(JSON.stringify(r));
