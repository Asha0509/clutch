const fs=require('fs'),path=require('path'),P=require('pptxgenjs');
const C={paper:'F8F7F3',white:'FFFFFF',muted:'F1EFE8',hair:'E4E1D8',ink:'0F1A33',ink2:'4A5468',ink3:'6B7385',navy:'15213D',navy2:'202E4A',orange:'F2A33A',teal:'2EC4B6',green:'0B7A55',greenBg:'E7F4EE',onNavy2:'AEB7C8',todo:'B42318'};
const MVP='https://github.com/Asha0509/clutch-releases/releases/latest';
const slides=[];let cur;
const slide=(dark,title,notes)=>{cur={dark,els:[],title,notes};slides.push(cur);
  if(title&&!cur.cover)T(.7,.5,11.9,.75,title,{size:30,head:1,color:dark?C.white:C.ink,valign:'top',isTitle:1});return cur};
const R=(x,y,w,h,fill,o={})=>cur.els.push({k:'r',x,y,w,h,fill,...o});
const T=(x,y,w,h,t,o={})=>cur.els.push({k:'t',x,y,w,h,t:Array.isArray(t)?t:[{t}],size:14,color:C.ink,...o});
const I=(x,y,w,h,src,alt)=>cur.els.push({k:'i',x,y,w,h,src:'img/'+src,alt});
const PH=824/1822, phone=(n,x,y,h,alt)=>I(x,y,h*PH,h,`phone_${n}.png`,alt);
const foot=(t)=>{T(.7,6.98,10.9,.28,slides.length+(t?'   |   '+t:''),{size:10,color:C.ink3,valign:'middle'});I(11.75,6.93,1.0,1.0*510/1704,'logo_horizontal.png','Clutch logo')};

// 1 ---------------------------------------------------------------- Overview
slide(true,null,'Clutch tells people with several credit cards the best way to pay, before they pay. The app is built and friends are testing the beta.');cur.coverTitle=1;
I(.6,.6,2.7,2.7*510/1707,'logo_reversed.png','Clutch logo');
T(.7,1.85,6.9,1.75,'Your cards owe you money. We collect.',{size:42,head:1,color:C.white,valign:'top',isTitle:1});
T(.7,3.72,6.3,.95,'An Android app that shows people with several credit cards the best way to pay, before they pay.',{size:18,color:C.onNavy2,valign:'top'});
[['Founder','Asha Jyothi Boddu'],['Sector','Consumer fintech'],['Stage','In beta testing'],['Location','Hyderabad'],['Contact','ashajyothi0509@gmail.com']].forEach(([a,b,todo],i)=>{
  const x=.7+(i%3)*2.35,y=5.15+Math.floor(i/3)*.85;
  T(x,y,2.25,.26,a,{size:11,color:C.onNavy2});T(x,y+.26,a=='Contact'?4:2.25,.34,b,{size:14,bold:1,color:todo?C.orange:C.white})});
phone('home',10.15,1.35,6.6,'Clutch home screen with sample data');phone('pay',7.75,.55,6.4,'Clutch pay screen suggesting a card, with sample data');
T(.7,6.98,5,.28,'App screens show sample data.',{size:10,color:C.onNavy2,valign:'middle'});

// 2 ---------------------------------------------------------------- Problem
slide(false,'The best card at one store can be the worst at the next','One real example from the banks\' own rules: the card that gives 250 rupees back at Amazon gives 50 at Flipkart, and the other way round. Now add caps, exclusions, milestones and fee waivers for every card you hold.');
R(.7,1.5,6.6,5.1,C.white,{radius:.16,line:C.hair});
T(1,1.7,6,.35,'Cashback on a ₹5,000 order',{size:16,bold:1});
R(1,2.14,.16,.16,C.navy);T(1.24,2.07,1.3,.3,'At Amazon',{size:12,color:C.ink2,valign:'middle'});
R(2.5,2.14,.16,.16,C.orange);T(2.74,2.07,1.4,.3,'At Flipkart',{size:12,color:C.ink2,valign:'middle'});
[['ICICI Amazon Pay',250,50],['Axis Flipkart',50,250],['Axis ACE',75,75]].forEach(([n,a,f],i)=>{const y=2.62+i*1.17;
  T(1,y,1.95,.84,n,{size:14,bold:1,valign:'middle'});
  [[a,C.navy],[f,C.orange]].forEach(([v,c],j)=>{const w=v/250*3.2;R(3,y+j*.43,w,.36,c,{radius:.05});T(3.1+w,y+j*.43,.8,.36,'₹'+v,{size:14,bold:1,valign:'middle'})})});
T(1,6.08,6.1,.42,'Amazon Pay rate is for Prime members. Before monthly or quarterly caps.',{size:11,color:C.ink3,valign:'middle'});
T(7.8,1.5,2.3,.75,'5.2 crore',{size:34,head:1,color:C.ink});T(7.8,2.2,2.3,.6,'people in India hold a credit card',{size:14,color:C.ink2});
T(10.5,1.5,2.3,.75,'22%',{size:34,head:1,color:C.ink});T(10.5,2.2,2.3,.6,'of them hold three or more',{size:14,color:C.ink2});
R(7.8,3.05,4.9,1.55,C.navy,{radius:.16});T(8.05,3.17,4.4,.3,'Where it started',{size:13,bold:1,color:C.orange});
T(8.05,3.48,4.45,1.05,'In a mall queue, I heard shoppers say how much easier life would be if an app told them which card to use. I asked them, and a few others, about it. That became Clutch.',{size:13,color:C.white,valign:'top'});
[['Too many rules, and they keep moving','Rates, caps, exclusions and fee waivers differ by card, and major banks changed rewards again in 2026.'],
 ['The loss is invisible','No bank tells you that another card in your wallet would have earned more.']].forEach(([h,b],i)=>{const y=4.92+i*.93;
  T(7.8,y,5,.3,h,{size:15,bold:1});T(7.8,y+.31,4.95,.54,b,{size:13,color:C.ink2,valign:'top'})});
foot('Sources: ICICI Bank and Axis Bank card pages; TransUnion CIBIL figures (March 2026) via press; 5paisa on 2026 reward changes.');

// 3 ---------------------------------------------------------------- Solution
slide(false,'Clutch finds your best card, then checks its own work','Three moments. Before paying: scan or pick a store, and see the best option with the reason. After paying: bank SMS are read on the phone, so tracking is automatic. Every month: compare our points estimate with the bank statement.');
R(.7,1.5,5.75,5.1,C.navy,{radius:.2});
phone('pay',1.25,1.72,4.4,'Pay screen: use HDFC Millennia, with the saving and the reason (sample data)');phone('card',3.9,1.72,4.4,'Card detail: dues, points and accuracy check (sample data)');
T(1.25,6.23,5,.26,'Sample data, not real offers or measured results',{size:10,color:C.onNavy2,valign:'middle'});
[['1','Before you pay','Scan the shop\'s QR or pick an online store and enter the amount. Clutch compares your cards, UPI and net banking, and shows the best one and why.'],
 ['2','After you pay','With your permission, it reads bank SMS on the phone to track spending, caps, milestones, fee waivers and due dates.'],
 ['3','When the statement arrives','Import the PDF and Clutch shows how close its points estimate was. If it is wrong, you can see it.']].forEach(([n,h,b],i)=>{const y=1.5+i*1.15;
  R(6.95,y+.02,.46,.46,C.orange,{radius:.23});T(6.95,y+.02,.46,.46,n,{size:16,bold:1,color:C.navy,align:'center',valign:'middle'});
  T(7.6,y,5.1,.34,h,{size:16,bold:1});T(7.6,y+.34,5.1,.74,b,{size:13,color:C.ink2,valign:'top'})});
R(6.95,5.05,5.75,1.55,C.muted,{radius:.16});
T(7.2,5.17,5.2,.3,'Why people would choose it',{size:14,bold:1});
[['Private','Data encrypted on the phone. No bank login.'],['Explained','Clear rules from the banks\' own pages, not a black box.'],['On your side','We don\'t plan to earn from selling you cards.']].forEach(([h,b],i)=>T(7.2+i*1.82,5.5,1.72,1.04,[{t:h,bold:1,br:1},{t:b,color:C.ink2}],{size:12,valign:'top'}));
foot('Technology: Android app, on-device rules engine, and a small machine-learning model that recognises the type of shop.');

// 4 ---------------------------------------------------------------- Business model
slide(false,'A free app, with a paid plan for heavy card users','We start with people who hold three or more cards, reach them where they already discuss cards, and test three prices. The SOM is our base case and an assumption until people pay.');
T(.7,1.5,3.6,.34,'Who it is for',{size:16,bold:1});
T(.7,1.86,3.55,1.5,'Android users with three or more cards who pay in full and want more from their normal spending. Mostly salaried and self-employed people in cities.',{size:14,color:C.ink2,valign:'top'});
T(.7,3.5,3.6,.34,'How we reach them',{size:16,bold:1});
T(.7,3.86,3.55,2.7,[{t:'Card communities such as TechnoFino and Reddit',bullet:1},{t:'Posts that explain each bank change in rupees',bullet:1},{t:'Referrals that earn free Plus time',bullet:1},{t:'Google Play, after the beta',bullet:1}],{size:14,color:C.ink2,valign:'top',gap:5});
R(4.7,1.5,3.95,5.1,C.white,{radius:.16,line:C.hair});
T(5,1.68,3.4,.34,'How we earn',{size:16,bold:1});
T(5,2.05,3.4,.8,[{t:'Free: ',bold:1,color:C.ink},{t:'best card before paying, spends, due dates'}],{size:13,color:C.ink2,valign:'top'});
T(5,2.75,3.4,1.0,[{t:'Clutch Plus: ',bold:1,color:C.ink},{t:'milestone and fee-waiver help, renewal advice, bank changes in rupees, statement checks'}],{size:13,color:C.ink2,valign:'top'});
[['Monthly','₹79'],['Quarterly','₹199'],['Yearly','₹599']].forEach(([a,b],i)=>{const y=3.95+i*.68,on=i==2;R(5,y,3.35,.58,on?C.navy:C.muted,{radius:.1});T(5.2,y,1.6,.58,a,{size:14,bold:1,color:on?C.white:C.ink,valign:'middle'});T(6.6,y,1.55,.58,b,{size:18,head:1,color:on?C.orange:C.ink,align:'right',valign:'middle'})});
T(5,6.06,3.4,.4,'Prices to be tested. No revenue yet.',{size:11,color:C.ink3,valign:'middle'});
T(9.1,1.5,3.6,.34,'Market, per year at ₹599',{size:16,bold:1});
[[C.navy,C.white,C.onNavy2,'TAM','₹3,115 crore','5.2 crore credit card holders',3.6],[C.orange,C.navy,C.navy,'SAM: our first market','₹630 crore','1.05 crore with 3+ cards, on Android',3.6],[C.navy2,C.white,C.onNavy2,'SOM, year 3','₹23 lakh','3,800 paying users (base case)',3.6]].forEach(([bg,c1,c2,a,b,d,w],i)=>{const y=1.95+i*1.57;R(9.1,y,w,1.45,bg,{radius:.16});T(9.35,y+.13,3.1,.26,a,{size:12,bold:1,color:c2});T(9.35,y+.4,3.2,.5,b,{size:24,head:1,color:c1,valign:'middle'});T(9.35,y+.95,3.2,.36,d,{size:12,color:c2,valign:'top'})});
foot('SOM assumes 2 lakh installs in year 3 and 1.9% paying (top-quarter start for apps in India and South-East Asia, RevenueCat 2026).');

// 5 ---------------------------------------------------------------- Traction
slide(false,'The product is built. Now we prove that people want it','We are honest about the stage: the app works, friends are testing it, and nobody has paid yet. We already know what we will test next and what counts as a pass.');
[['69','cards from 14 banks, each with its source'],['8','beta versions released, 0.1.0 to 0.1.7'],['325','automated engine and app tests passing'],['135','web pages checked for rule changes daily']].forEach(([n,l],i)=>{const x=.7+i*3.02;R(x,1.5,2.84,1.6,i==0?C.navy:C.white,{radius:.16,line:i==0?null:C.hair});T(x+.25,1.62,2.4,.72,n,{size:36,head:1,color:i==0?C.orange:C.ink,valign:'middle'});T(x+.25,2.34,2.4,.6,l,{size:13,color:i==0?C.white:C.ink2,valign:'top'})});
T(.7,3.45,3.8,.34,'How far we have come',{size:16,bold:1});
R(.79,4.05,.02,2.2,C.hair);
[['The idea','Talking to shoppers in a mall queue'],['November','Web prototype with 9 cards'],['3 December','First Android beta'],['7 December','Version 0.1.7: 69 cards, SMS tracking, statement check']].forEach(([a,b],i)=>{const y=3.9+i*.67;R(.7,y+.06,.2,.2,i==3?C.orange:C.teal,{radius:.1});T(1.1,y,3.5,.62,[{t:a,bold:1,color:C.ink,br:1},{t:b}],{size:12,color:C.ink2,valign:'top'})});
R(4.85,3.4,4.85,3.2,C.muted,{radius:.16});
T(5.1,3.55,4.4,.34,'What we will prove next',{size:16,bold:1});
[['It works','Points estimate within 5% of real statements'],['It is worth it','Typical gain of ₹1,800+ a year'],['People pay','6 of 30 people outside our circle'],['People stay','Half of monthly payers renew']].forEach(([a,b],i)=>{const y=4.02+i*.61;if(i)R(5.1,y-.04,4.35,.01,C.hair);T(5.1,y,1.3,.5,a,{size:13,bold:1,valign:'middle'});T(6.42,y,3.15,.5,b,{size:13,color:C.ink2,valign:'middle'})});
R(9.92,3.4,2.78,3.2,C.navy,{radius:.16});T(10.1,3.52,2.42,.34,'Try the MVP',{size:16,bold:1,color:C.white,align:'center'});
I(10.46,3.95,1.7,1.7,'qr_mvp.png','QR code to download the Clutch Android beta');
T(10.05,5.75,2.52,.72,[{t:'Download the Android beta',bold:1,color:C.orange,link:MVP,br:1},{t:'Install steps are on the page'}],{size:11,color:C.onNavy2,align:'center',valign:'top'});
foot('As of 7 December 2026. No paying users or revenue yet.');

// 6 ---------------------------------------------------------------- Team
slide(false,'A founder who builds, tests and ships','I am a solo founder. I have already taken Clutch from a conversation in a mall queue to a working Android app. What I need next is people who know payments, the law and consumer growth.');
R(.7,1.5,5.75,5.1,C.navy,{radius:.2});
R(1.05,1.85,1.3,1.3,C.orange,{radius:.65});T(1.05,1.85,1.3,1.3,'AJ',{size:32,head:1,color:C.navy,align:'center',valign:'middle'});
T(2.65,1.85,3.6,.5,'Asha Jyothi Boddu',{size:22,head:1,color:C.white,valign:'middle'});T(2.65,2.36,3.6,.3,'Solo founder',{size:14,bold:1,color:C.orange});T(2.65,2.68,3.65,.55,'Final-year B.Tech, Computer Science (AI and ML), BVRIT Hyderabad',{size:12,color:C.onNavy2,valign:'top'});
T(1.05,3.5,5.1,.3,'Why I am building this',{size:14,bold:1,color:C.white});
T(1.05,3.82,5.1,1.2,'I heard strangers in a mall queue wish for this, so I asked them more and kept refining. Clutch is the answer I could build: clear, private and on the customer\'s side.',{size:14,color:C.onNavy2,valign:'top'});
T(1.05,5.1,5.1,.3,'The team today',{size:14,bold:1,color:C.white});
T(1.05,5.42,5.1,.55,'One founder, with friends testing the beta. No co-founder, employees or formal advisors yet.',{size:14,color:C.onNavy2,valign:'top'});
T(1.05,6.12,5.1,.3,[{t:'github.com/Asha0509',color:C.orange,link:'https://github.com/Asha0509'},{t:'\u00a0\u00a0|\u00a0\u00a0'},{t:'LinkedIn',color:C.orange,link:'https://linkedin.com/in/asha-jyothi-b4186428a'}],{size:12,color:C.white});
T(6.95,1.5,5.7,.34,'Why I can build it',{size:16,bold:1});
[['Payments','Built a planner for failed UPI AutoPay payments that respects the retry rules'],['Fintech','Finalist, Code by Groww 2026: one of 9 from 2,900+ registrations'],['Engineering','Top 0.5% in Flipkart GRiD 8.0, from 400,000+ applicants'],['Leadership','Co-founded the A.S.P.I.R.E AI club: 9 events, 100+ students']].forEach(([a,b],i)=>{const y=1.95+i*.72;R(6.95,y,5.75,.62,C.white,{radius:.1,line:C.hair});T(7.15,y,1.35,.62,a,{size:13,bold:1,valign:'middle'});T(8.5,y,4.05,.62,b,{size:12,color:C.ink2,valign:'middle'})});
R(6.95,5.0,5.75,1.6,C.muted,{radius:.16});T(7.2,5.1,5.2,.32,'Who I want beside me next',{size:15,bold:1});
T(7.2,5.46,5.3,1.08,[{t:'A payments or banking expert who knows card rules',bullet:1},{t:'A legal advisor on data protection and finance',bullet:1},{t:'Someone who has grown a paid consumer app',bullet:1}],{size:13,color:C.ink2,valign:'top',gap:3});
foot('');

// 7 ---------------------------------------------------------------- Roadmap
slide(true,'Our five-year plan: earn trust first, then grow','Each stage has to earn the next one. The programme can help most in the first year, with customer validation, pricing and legal guidance.');
R(.95,2.03,11.5,.03,C.onNavy2);
[['2027','Prove it','Finish the beta. Paid test with 30 people. Google Play. 300-person pilot.'],['2028','Go deep in one city','About 3,000 users, who can choose to share, anonymously, which shops earn rewards.'],['2029','Go wider','More cities, banks and cards. iPhone app. Regional languages.'],['2030','Add customers','A plan for small-business owners who spend on cards.'],['2031','Open it up','Offer our card rules to other apps. Any shared user data needs consent.']].forEach(([y,h,b],i)=>{const x=.7+i*2.41;R(x+.02,1.9,.28,.28,i==0?C.orange:C.teal,{radius:.14});T(x,1.42,2.2,.4,y,{size:18,head:1,color:C.white,valign:'middle'});T(x,2.35,2.25,.62,h,{size:15,bold:1,color:C.white,valign:'top'});T(x,2.75,2.2,1.5,b,{size:13,color:C.onNavy2,valign:'top'})});
R(.7,4.55,5.85,2.1,C.navy2,{radius:.16});T(.98,4.7,5.3,.34,'How the Women Startup Program can help',{size:15,bold:1,color:C.orange});
T(.98,5.1,5.35,1.45,[{t:'Reach and interview the right first customers',bullet:1},{t:'Challenge our pricing and business model',bullet:1},{t:'Guide us on data protection and financial rules',bullet:1},{t:'Learn alongside other women founders',bullet:1}],{size:13,color:C.white,valign:'top',gap:3});
R(6.85,4.55,5.85,2.1,C.navy2,{radius:.16});T(7.13,4.7,5.3,.34,'Where funding would go',{size:15,bold:1,color:C.orange});
[['Product and card data',35],['Customer validation',30],['Legal and security',20],['Early marketing',15]].forEach(([a,v],i)=>{const y=5.12+i*.36;T(7.13,y,2.1,.3,a,{size:13,color:C.white,valign:'middle'});R(9.3,y+.06,v/35*2.4,.18,C.teal,{radius:.04});T(9.4+v/35*2.4,y,.7,.3,v+'%',{size:13,bold:1,color:C.white,valign:'middle'})});
T(.7,6.98,10,.28,'Plans beyond 2027 depend on what each stage proves.',{size:10,color:C.onNavy2,valign:'middle'});

// 8 ---------------------------------------------------------------- Appendix
slide(false,'Appendix: we know the field we are entering','We are not the only app in this space. Based on public pages only; we have not tested every app ourselves.');
const cols=[[.7,2.5],[3.3,3.1],[6.5,3.0],[9.6,3.1]];
R(.7,1.5,12,.5,C.navy,{radius:.08});['App','Best card before paying','Points checked vs statement','Approach'].forEach((h,i)=>T(cols[i][0]+.2,1.5,cols[i][1]-.2,.5,h,{size:13,bold:1,color:C.white,valign:'middle'}));
R(.7,2.08,12,.68,C.greenBg,{radius:.08});
[['Clutch','Yes','Yes, new in our beta','Bank SMS and PDFs, kept on the phone'],['Zenidhi','Yes','Yes','Free today; reads bank emails via Gmail'],['SaveSage','Yes','Not seen on its site','Paid plans, plus bill payment and loans'],['CRED','Not its main focus','Not its main focus','Bill payment, rewards store, lending']].forEach((r,i)=>{const y=2.08+i*.74;if(i>1)R(.7,y-.04,12,.01,C.hair);r.forEach((v,j)=>T(cols[j][0]+.2,y,cols[j][1]-.2,.68,v,{size:14,bold:j==0||i==0&&j<3,color:j==0?C.ink:(i==0?C.green:C.ink2),valign:'middle'}))});
T(.7,5.25,12,.34,'Where we aim to be different',{size:16,bold:1});
[['Private by design','Spending data stays on the phone. No account, and no server that holds it.'],['QR, SMS and statement together','Clutch can link the shop\'s QR, the bank SMS and the statement for one payment.'],['Bank changes in rupees','What a new rule would cost you, based on your own spending. Engine built; data being added.']].forEach(([h,b],i)=>T(.7+i*4.1,5.62,3.8,1.2,[{t:h,bold:1,color:C.ink,br:1},{t:b}],{size:13,color:C.ink2,valign:'top'}));
foot('Based on public websites read in December 2026 (zenidhi.com, savesage.club, press). Apps were not tested.');

// ------------------------------------------------------------------ HTML
const esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;');
const html=`<!doctype html><meta charset=utf-8><title>Clutch pitch deck</title><style>
@font-face{font-family:Inter;font-weight:400;src:url(img/Inter-Regular.ttf)}@font-face{font-family:Inter;font-weight:600;src:url(img/Inter-SemiBold.ttf)}@font-face{font-family:Poppins;font-weight:600;src:url(img/Poppins-SemiBold.ttf)}
@page{size:13.333in 7.5in;margin:0}*{box-sizing:border-box;margin:0}body{-webkit-print-color-adjust:exact}
section{position:relative;width:13.333in;height:7.5in;overflow:hidden;break-after:page}section:last-child{break-after:auto}section>*{position:absolute}
.t{display:flex;flex-direction:column;font-family:Inter;line-height:1.28}.h{font-family:Poppins;font-weight:600;line-height:1.15}h1{font-weight:600}</style>`+slides.map((s,n)=>`<section style="background:#${s.dark?C.navy:C.paper}">`+s.els.map((e,i)=>{const b=`left:${e.x}in;top:${e.y}in;width:${e.w}in;height:${e.h}in;`;
  if(e.k=='r')return`<div style="${b}background:#${e.fill};${e.radius?`border-radius:${e.radius}in;`:''}${e.line?`border:1px solid #${e.line}`:''}"></div>`;
  if(e.k=='i')return`<img style="${b}" src="${e.src}" alt="${esc(e.alt)}">`;
  const ps=[[]];e.t.forEach((r,j)=>{ps.at(-1).push(r);if((r.br||r.bullet)&&j<e.t.length-1)ps.push([])});
  const inner=ps.map((p,j)=>`<div style="${p[0].bullet?`padding-left:.2in;position:relative;`:''}${e.gap&&j<ps.length-1?`margin-bottom:${e.gap}pt`:''}">${p[0].bullet?'<span style="position:absolute;left:0">•</span>':''}${p.map(r=>`<span style="${r.bold?'font-weight:600;':''}${r.color?`color:#${r.color}`:''}">${r.link?`<a href="${r.link}" style="color:inherit">${esc(r.t)}</a>`:esc(r.t)}</span>`).join('')}</div>`).join('');
  const tag=e.isTitle?'h1':'div';
  return`<${tag} class="t ${e.head?'h':''}" data-s="${n+1}" style="${b}font-size:${e.size}pt;color:#${e.color};text-align:${e.align||'left'};justify-content:${e.valign=='middle'?'center':'flex-start'};${e.bold?'font-weight:600':''}">${inner}</${tag}>`}).join('')+'</section>').join('');
fs.writeFileSync('deck.html',html);

// ------------------------------------------------------------------ PPTX
(async()=>{const p=new P();p.layout='LAYOUT_WIDE';p.title='Clutch pitch deck';p.theme={headFontFace:'Poppins',bodyFontFace:'Inter'};
for(const [n,bg] of [['LIGHT',C.paper],['DARK',C.navy]])p.defineSlideMaster({title:n,background:{color:bg},objects:[{placeholder:{options:{name:'title',type:'title',x:.7,y:.5,w:11.9,h:.75,margin:0,fontSize:30,bold:true,align:'left',valign:'top',color:n=='DARK'?C.white:C.ink},text:''}}]});
for(const s of slides){const sl=p.addSlide({masterName:s.dark?'DARK':'LIGHT'});if(s.notes)sl.addNotes(s.notes);let k=0;
 for(const e of s.els){const b={x:e.x,y:e.y,w:e.w,h:e.h};k++;
  if(e.k=='r')sl.addShape(e.radius?'roundRect':'rect',{...b,fill:{color:e.fill},line:e.line?{color:e.line,width:.75}:undefined,rectRadius:e.radius||undefined,objectName:'Shape '+k});
  else if(e.k=='i')sl.addImage({...b,path:e.src,altText:e.alt,objectName:e.alt});
  else if(e.isTitle)sl.addText(e.t[0].t,{placeholder:'title',...b,fontSize:e.size,bold:true,color:e.color,margin:0,align:'left',valign:'top'});
  else sl.addText(e.t.map((r,j)=>({text:r.t,options:{bold:!!(r.bold||e.bold||e.head),color:r.color||e.color,...(r.link?{hyperlink:{url:r.link}}:{}),...(r.bullet?{bullet:{indent:12},paraSpaceAfter:e.gap||0}:{}),breakLine:!!((r.br||r.bullet)&&j<e.t.length-1)}})),{...b,isTextBox:true,margin:0,fontSize:e.size,...(e.head?{fontFace:'Poppins'}:{}),align:e.align||'left',valign:e.valign||'top',objectName:'Text '+k});
 }}
await p.writeFile({fileName:'out/Clutch-pitch-deck.pptx'});console.log('pptx ok',slides.length)})();
