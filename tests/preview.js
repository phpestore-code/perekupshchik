const previewScene48=location.pathname.split('/').pop().split('.')[0];
window.fetch=async()=>({ok:true,json:async()=>({id:1,nick:'Александр',cash:2460000,jobs:67,left:null,homes:[{id:14,kind:1,rent:54000}],market:[{id:23,kind:2,nick:'Мария',owner:2,price:2050000}],top:[{nick:'Александр',jobs:67},{nick:'Мария',jobs:30}]})});
localStorage.removeItem('estate-online-v1');
if(!['intro','login'].includes(previewScene48))localStorage.setItem('estate-online-v1',JSON.stringify({expires_at:4102444800}));
onload=async()=>{
 const click=id=>document.querySelector('[data-do="'+id+'"]').click();
 if(previewScene48!=='intro'){click('connect');await new Promise(r=>setTimeout(r,25))}
 if(!['intro','login','desk'].includes(previewScene48))click(previewScene48)
};
