const fs=require('fs'),path=require('path'),P=require('pptxgenjs');
const C={paper:'F8F7F3',white:'FFFFFF',muted:'F1EFE8',hair:'E4E1D8',ink:'0F1A33',ink2:'4A5468',ink3:'6B7385',navy:'15213D',navy2:'202E4A',orange:'F2A33A',teal:'2EC4B6',green:'0B7A55',greenBg:'E7F4EE',onNavy2:'AEB7C8',todo:'B42318'};
const MVP='https://github.com/Asha0509/clutch-releases/releases/latest';
const slides=[];let cur;
const slide=(dark,title,notes)=>{cur={dark,els:[],title,notes};slides.push(cur);
  if(title&&!cur.cover)T(.7,.5,11.9,.75,title,{size:30,head:1,color:dark?C.white:C.ink,valign:'top',isTitle:1});return cur};
const R=(x,y,w,h,fill,o={})=>cur.els.push({k:'r',x,y,w,h,fill,...o});
const T=(x,y,w,h,t,o={})=>cur.els.push({k:'t',x,y,w,h,t:Array.isArray(t)?t:[{t}],size:14,color:C.ink,...o});
const I=(x,y,w,h,src,alt)=>cur.els.push({k:'i',x,y,w,h,src:'img/'+src,alt});
const D=(x,y,d,pct,c,bg,alt,o={})=>cur.els.push({k:'d',x,y,w:d,h:d,pct,c,bg,alt,...o});
const PH=824/1822, phone=(n,x,y,h,alt)=>I(x,y,h*PH,h,`phone_${n}.png`,alt);
const foot=(t)=>{T(.7,6.98,10.9,.28,slides.length+(t?'   |   '+t:''),{size:10,color:C.ink3,valign:'middle'});I(11.75,6.93,1.0,1.0*510/1704,'logo_horizontal.png','Clutch logo')};

const tag=(a,b)=>T(.7,.22,11.9,.26,[{t:a.toUpperCase(),bold:1,color:cur.dark?C.orange:C.ink},{t:'\u00a0\u00a0|\u00a0\u00a0'+b}],{size:11,color:cur.dark?C.onNavy2:C.ink3,valign:'middle'});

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
slide(false,'The best card at one store can be the worst at the next','One real example from the banks\' own rules: the card that gives 250 rupees back at Amazon gives 50 at Flipkart, and the other way round. Now add caps, exclusions, milestones and fee waivers for every card you hold.');tag('Problem','It started in a mall queue');
R(.7,1.5,6.6,5.1,C.white,{radius:.16,line:C.hair});
T(1,1.7,6,.35,'Cashback on a ₹5,000 order',{size:16,bold:1});
R(1,2.14,.16,.16,C.navy);T(1.24,2.07,1.3,.3,'At Amazon',{size:12,color:C.ink2,valign:'middle'});
R(2.5,2.14,.16,.16,C.orange);T(2.74,2.07,1.4,.3,'At Flipkart',{size:12,color:C.ink2,valign:'middle'});
[['ICICI Amazon Pay',250,50],['Axis Flipkart',50,250],['Axis ACE',75,75]].forEach(([n,a,f],i)=>{const y=2.62+i*1.17;
  T(1,y,1.95,.84,n,{size:14,bold:1,valign:'middle'});
  [[a,C.navy],[f,C.orange]].forEach(([v,c],j)=>{const w=v/250*3.2;R(3,y+j*.43,w,.36,c,{radius:.05,an:['left',i]});T(3.1+w,y+j*.43,.8,.36,'₹'+v,{size:14,bold:1,valign:'middle',an:['fade',i]})})});
T(1,6.08,6.1,.42,'Amazon Pay rate is for Prime members. Before monthly or quarterly caps.',{size:11,color:C.ink3,valign:'middle'});
T(7.8,1.5,2.3,.75,'5.2 crore',{size:34,head:1,color:C.ink});T(7.8,2.2,2.3,.6,'people in India hold a credit card',{size:14,color:C.ink2});
D(10.15,1.46,1.34,22,C.orange,C.hair,'22% of cardholders hold three or more cards',{an:['fade',3]});T(10.15,1.46,1.34,1.34,'22%',{size:16,head:1,align:'center',valign:'middle'});T(11.6,1.62,1.1,1.02,'of them hold three or more',{size:13,color:C.ink2,valign:'middle'});
R(7.8,3.05,4.9,1.55,C.navy,{radius:.16});T(8.05,3.17,4.4,.3,'Where it started',{size:13,bold:1,color:C.orange});
T(8.05,3.48,4.45,1.05,'In a mall queue, I heard shoppers say how much easier life would be if an app told them which card to use. I asked them, and a few others, about it. That became Clutch.',{size:13,color:C.white,valign:'top'});
[['Too many rules, and they keep moving','Rates, caps, exclusions and fee waivers differ by card, and major banks changed rewards again in 2026.'],
 ['The loss is invisible','No bank tells you that another card in your wallet would have earned more.']].forEach(([h,b],i)=>{const y=4.92+i*.93;
  T(7.8,y,5,.3,h,{size:15,bold:1});T(7.8,y+.31,4.95,.54,b,{size:13,color:C.ink2,valign:'top'})});
foot('Sources: ICICI Bank and Axis Bank card pages; TransUnion CIBIL figures (March 2026) via press; 5paisa on 2026 reward changes.');

// 3 ---------------------------------------------------------------- Solution
slide(false,'Clutch finds your best card, then checks its own work','Three moments. Before paying: scan or pick a store, and see the best option with the reason. After paying: bank SMS are read on the phone, so tracking is automatic. Every month: compare our points estimate with the bank statement.');tag('Solution','What the people in that queue wished for');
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
slide(false,'A free app, with a paid plan for heavy card users','We start with people who hold three or more cards, reach them where they already discuss cards, and test three prices. The SOM is our base case and an assumption until people pay. Slide 11 shows the projection and its assumptions.');tag('Business model and market','How the wish becomes a business');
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
[[C.navy,C.white,C.onNavy2,'TAM','₹3,115 crore','5.2 crore credit card holders'],[C.orange,C.navy,C.navy,'SAM: our first market','₹630 crore','1.05 crore with 3+ cards, on Android'],[C.navy2,C.white,C.onNavy2,'SOM, year 3 (base case)','₹23 lakh','3,800 new paying users'],[C.white,C.ink,C.ink2,'Year 5 (base case)','₹1.3 crore','About 22,000 paying users']].forEach(([bg,c1,c2,a,b,d],i)=>{const y=1.95+i*1.18;R(9.1,y,3.6,1.1,bg,{radius:.14,line:bg==C.white?C.hair:null});T(9.35,y+.09,3.2,.24,a,{size:11,bold:1,color:c2});T(9.35,y+.33,3.2,.42,b,{size:21,head:1,color:c1,valign:'middle'});T(9.35,y+.78,3.2,.26,d,{size:11,color:c2,valign:'top'})});
foot('SOM assumes 2 lakh installs and 1.9% paying (where the region\'s top quarter of apps starts, RevenueCat 2026). Workings: slides 9 and 11.');

// 5 ---------------------------------------------------------------- Traction
slide(false,'The product is built. Now we prove that people want it','We are honest about the stage: the app works, friends are testing it, and nobody has paid yet. The 200 rupees is one example from the banks\' own rules, not a user result. We already know what we will test next and what counts as a pass.');tag('Traction','From a conversation to a working app');
[['₹200','extra cashback from the right card on one order*'],['69','cards from 14 banks, each with its source'],['24 days','from web prototype to today\'s Android app'],['135','web pages checked for rule changes daily']].forEach(([n,l],i)=>{const x=.7+i*3.02;R(x,1.5,2.84,1.6,i==0?C.navy:C.white,{radius:.16,line:i==0?null:C.hair});T(x+.25,1.62,2.4,.72,n,{size:36,head:1,color:i==0?C.orange:C.ink,valign:'middle'});T(x+.25,2.34,2.45,.68,l,{size:13,color:i==0?C.white:C.ink2,valign:'top'})});
T(.7,3.45,3.8,.34,'How far we have come',{size:16,bold:1});
R(.79,4.05,.02,2.2,C.hair);
[['The idea','Talking to shoppers in a mall queue'],['November','Web prototype with 9 cards'],['3 December','First Android beta'],['7 December','Version 0.1.7: 69 cards, SMS tracking, statement check']].forEach(([a,b],i)=>{const y=3.9+i*.67;R(.7,y+.06,.2,.2,i==3?C.orange:C.teal,{radius:.1});T(1.1,y,3.5,.62,[{t:a,bold:1,color:C.ink,br:1},{t:b}],{size:12,color:C.ink2,valign:'top'})});
R(4.85,3.4,4.85,3.2,C.muted,{radius:.16});
T(5.1,3.55,4.4,.34,'What we will prove next',{size:16,bold:1});
[['It works','Points estimate within 5% of real statements'],['It is worth it','Typical gain of ₹1,800+ a year'],['People pay','6 of 30 people outside our circle'],['People stay','Half of monthly payers renew']].forEach(([a,b],i)=>{const y=4.02+i*.61;if(i)R(5.1,y-.04,4.35,.01,C.hair);T(5.1,y,1.3,.5,a,{size:13,bold:1,valign:'middle'});T(6.42,y,3.15,.5,b,{size:13,color:C.ink2,valign:'middle'})});
R(9.92,3.4,2.78,3.2,C.navy,{radius:.16});T(10.1,3.52,2.42,.34,'Try the MVP',{size:16,bold:1,color:C.white,align:'center'});
I(10.46,3.95,1.7,1.7,'qr_mvp.png','QR code to download the Clutch Android beta');
T(10.05,5.75,2.52,.72,[{t:'Download the Android beta',bold:1,color:C.orange,link:MVP,br:1},{t:'Install steps are on the page'}],{size:11,color:C.onNavy2,align:'center',valign:'top'});
foot('*₹5,000 order, from bank rules: ICICI Amazon Pay (Prime) vs Axis Flipkart at Amazon, before caps. No paying users or revenue yet.');

// 6 ---------------------------------------------------------------- Team
slide(false,'A founder who builds, tests and ships','I am a solo founder. I have already taken Clutch from a conversation in a mall queue to a working Android app. What I need next is people who know payments, the law and consumer growth.');tag('Team','The person who asked the queue more questions');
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
slide(true,'From one mall queue to every checkout','Each stage has to earn the next one. The programme can help most in the first year, with customer validation, pricing and legal guidance.');tag('Roadmap','The next five years: earn trust first, then grow');
R(.95,2.03,11.5,.03,C.onNavy2);
[['2027','Prove it','Finish the beta. Paid test with 30 people. Google Play. 300-person pilot.'],['2028','Go deep in one city','A 3,000-person pilot. Users can choose to share, anonymously, which shops earn rewards.'],['2029','Go wider','More cities, banks and cards. iPhone app. Regional languages.'],['2030','Add customers','A plan for small-business owners who spend on cards.'],['2031','Open it up','Offer our card rules to other apps. Any shared user data needs consent.']].forEach(([y,h,b],i)=>{const x=.7+i*2.41;R(x+.02,1.9,.28,.28,i==0?C.orange:C.teal,{radius:.14});T(x,1.42,2.2,.4,y,{size:18,head:1,color:C.white,valign:'middle'});T(x,2.35,2.25,.62,h,{size:15,bold:1,color:C.white,valign:'top'});T(x,2.75,2.2,1.5,b,{size:13,color:C.onNavy2,valign:'top'})});
R(.7,4.55,5.85,2.1,C.navy2,{radius:.16});T(.98,4.7,5.3,.34,'How the Women Startup Program can help',{size:15,bold:1,color:C.orange});
T(.98,5.1,5.35,1.45,[{t:'Reach and interview the right first customers',bullet:1},{t:'Challenge our pricing and business model',bullet:1},{t:'Guide us on data protection and financial rules',bullet:1},{t:'Learn alongside other women founders',bullet:1}],{size:13,color:C.white,valign:'top',gap:3});
R(6.85,4.55,5.85,2.1,C.navy2,{radius:.16});T(7.13,4.7,5.3,.34,'Where funding would go',{size:15,bold:1,color:C.orange});
[['Product and card data',35],['Customer validation',30],['Legal and security',20],['Early marketing',15]].forEach(([a,v],i)=>{const y=5.12+i*.36;T(7.13,y,2.1,.3,a,{size:13,color:C.white,valign:'middle'});R(9.3,y+.06,v/35*2.4,.18,C.teal,{radius:.04,an:['left',i]});T(9.4+v/35*2.4,y,.7,.3,v+'%',{size:13,bold:1,color:C.white,valign:'middle'})});
T(.7,6.98,10,.28,'Plans beyond 2027 depend on what each stage proves.',{size:10,color:C.onNavy2,valign:'middle'});

// ================================================================== Appendix

// 8 ---------------------------------------------------------------- Market proof
slide(false,'More cards, more spending and more rules to track','Cards and spending are growing, more people hold three or more cards, and banks keep changing the rules. The 71 percent comes from a competitor\'s survey of its own users, so it shows a direction and not the whole country.');tag('Appendix: market proof','Is it more than one queue?');
const GREY='B9C0CD';
[['12.67 crore','credit cards in India, up 11% in a year','RBI data, October',[['2025',11.41,'11.41 cr'],['2026',12.67,'12.67 cr']]],['₹2.45 lakh crore','spent in one month, up 14.4% in a year','RBI data, October',[['2025',2.14,'₹2.14 L cr'],['2026',2.45,'₹2.45 L cr']]],['12% to 22%','share holding three or more cards, over ten years','TransUnion CIBIL, 2026',[['Then',12,'12%'],['Now',22,'22%']]],['71%','rarely or never track their reward points*','SaveSage survey, 2025',null]].forEach(([n,l,src,d],i)=>{const x=.7+i*3.05;R(x,1.5,2.85,2.75,C.white,{radius:.16,line:C.hair});T(x+.2,1.6,2.55,.5,n,{size:21,head:1,valign:'middle'});T(x+.2,2.1,2.5,.5,l,{size:12,color:C.ink2,valign:'top'});
 if(d){const m=d[1][1];d.forEach(([yr,v,lab],j)=>{const y=2.86+j*.46,w=v/m*1.1;T(x+.2,y,.46,.3,yr,{size:11,color:C.ink2,valign:'middle'});R(x+.68,y+.03,w,.24,j?C.orange:GREY,{radius:.04,an:['left',i]});T(x+.75+w,y,.95,.3,lab,{size:11,bold:j==1,color:C.ink,valign:'middle',an:['fade',i]})})}else D(x+.82,2.64,1.22,71,C.orange,C.hair,'71% rarely or never track their reward points',{an:['fade',i]});
 T(x+.2,3.92,2.5,.24,src,{size:10,color:C.ink3,valign:'middle'})});
T(.7,4.4,8,.32,'In the news',{size:16,bold:1});
[['Rules keep changing','SBI Card adds a 1% fee on transport payments above ₹30,000 and fuel above ₹50,000 a cycle.','Free Press Journal, 30 Nov 2026','https://www.freepressjournal.in/business/credit-card-rules-change-in-december-sbi-adds-fees-as-rbl-restores-rewards'],
 ['Cards keep growing','India added 14 lakh credit cards in October 2026 alone.','MediaNama, 30 Nov 2026','https://www.medianama.com/2026/11/223-india-1-40m-credit-cards-october-2026/'],
 ['More people hold them','Cardholders grew from 1.4 crore to 5.2 crore in ten years.','Business Today, 8 Jul 2026','https://www.businesstoday.in/personal-finance/banking/story/after-8-3-times-surge-in-outstanding-balances-is-credit-card-growth-now-plateauing-heres-what-a-new-report-shows-541790-2026-07-08'],
 ['Investors see it too','SaveSage, a card rewards app, raised $1 million and reported over 2 lakh users.','CIOL, 31 Oct 2025','https://www.ciol.com/funding-acquistion-merger/savesage-raises-1-million-to-expand-ai-driven-credit-card-rewards-platform-10609251']].forEach(([h,b,src,u],i)=>{const x=.7+i*3.05,y=4.8;R(x,y,2.85,1.8,C.muted,{radius:.12});T(x+.2,y+.1,2.5,.27,h,{size:13,bold:1});T(x+.2,y+.4,2.5,1.08,b,{size:12,color:C.ink2,valign:'top'});T(x+.2,y+1.49,2.5,.22,[{t:src,link:u}],{size:10,color:C.ink3,valign:'middle'})});
foot('*5,000 people from SaveSage\'s own user base in nine cities, so not a sample of all cardholders.');

// 9 ---------------------------------------------------------------- TAM SAM SOM
slide(false,'How we sized the market, step by step','We count people first, then multiply by our yearly price of 599 rupees. TAM and SAM are ceilings: they assume everybody pays. The SOM is what our base case reaches in year three.');tag('Appendix: market size','How many people are in that queue?');
R(.7,1.5,5.1,5.1,C.navy,{radius:2.55,an:['fade',0]});
T(1.7,1.78,3.1,.28,'TAM',{size:13,bold:1,color:C.onNavy2,align:'center',an:['fade',0]});T(1.5,2.06,3.5,.5,'₹3,115 crore',{size:24,head:1,color:C.white,align:'center',valign:'middle',an:['fade',0]});
R(1.45,2.95,3.6,3.6,C.orange,{radius:1.8,an:['fade',1]});
T(1.9,3.4,2.7,.28,'SAM',{size:13,bold:1,color:C.navy,align:'center',an:['fade',1]});T(1.7,3.68,3.1,.5,'₹630 crore',{size:24,head:1,color:C.navy,align:'center',valign:'middle',an:['fade',1]});
R(2.4,4.75,1.7,1.7,C.white,{radius:.85,an:['fade',2]});
T(2.5,5.18,1.5,.25,'SOM, year 3',{size:11,bold:1,color:C.ink2,align:'center',an:['fade',2]});T(2.45,5.44,1.6,.42,'₹23 lakh',{size:17,head:1,align:'center',valign:'middle',an:['fade',2]});
[['TAM: everyone with a credit card','5.2 crore people × ₹599 a year','Cardholders: TransUnion CIBIL, March 2026',C.navy],['SAM: the people we can serve first','5.2 crore × 22% with 3+ cards × 92% on Android = 1.05 crore people × ₹599','Android share of phones in India: StatCounter',C.orange],['SOM: what we could win in year 3','2 lakh installs × 1.9% who pay = 3,800 new paying users × ₹599','Installs are our assumption. 1.9% is where the top quarter of apps in India and South-East Asia starts: RevenueCat, 2026',C.teal]].forEach(([h,b,s,c],i)=>{const y=1.5+i*1.3;R(6.4,y,6.3,1.18,C.white,{radius:.12,line:C.hair});R(6.4,y+.14,.07,.9,c);T(6.7,y+.09,5.8,.28,h,{size:14,bold:1});T(6.7,y+.38,5.9,.3,b,{size:11,color:C.ink,valign:'middle'});T(6.7,y+.7,5.8,.42,s,{size:10,color:C.ink3,valign:'top'})});
R(6.4,5.45,6.3,1.15,C.muted,{radius:.12});T(6.7,5.55,5.8,.28,'Why start small?',{size:14,bold:1});T(6.7,5.84,5.8,.68,'People with three or more cards have the most rules to juggle. We earn their trust first, then widen to everyone with a card.',{size:13,color:C.ink2,valign:'top'});
foot('Circles are not to scale. TAM and SAM assume everyone pays, so they are ceilings, not forecasts.');

// 10 --------------------------------------------------------------- User flow
slide(false,'How someone uses Clutch, from install to statement','Set up once. Then one quick check before paying, with tracking done from bank SMS. Once a month, import the statement to see how accurate we were. Clutch never moves money.');tag('Appendix: user flow','Back at the counter, with Clutch');
[['Set up once','home',[['Add your cards','Bank, card name and last 4 digits. Never the full number.'],['Allow bank SMS','Optional. Up to 180 days of past spending is imported.'],['See where you stand','Spending, due dates and milestones.']]],
 ['Every time you pay','pay',[['Scan or pick a store','Scan the shop\'s QR, or choose an online store.'],['Enter the amount','See the best card, the saving and the reason.'],['Pay as usual','Tap your card or open your UPI app. Clutch never moves money.']]],
 ['After you pay','card',[['Tracking updates','The bank SMS records the payment on the right card.'],['Get timely alerts','Due dates, milestones and fee waivers.'],['Check the statement','Import the PDF to compare points with our estimate.']]]].forEach(([h,p,st],i)=>{const x=.7+i*4.07;R(x,1.5,3.87,5.1,i==1?C.navy:C.white,{radius:.18,line:i==1?null:C.hair});
 T(x+.22,1.64,3.4,.38,h,{size:17,head:1,color:i==1?C.orange:C.ink,valign:'middle'});phone(p,x+.2,2.2,3.7,h+': app screen with sample data');
 st.forEach(([a,b],j)=>{const y=2.2+j*1.42;R(x+2.03,y,.3,.3,C.orange,{radius:.15});T(x+2.03,y,.3,.3,String(i*3+j+1),{size:11,bold:1,color:C.navy,align:'center',valign:'middle'});T(x+2.03,y+.35,1.75,1.05,[{t:a,bold:1,color:i==1?C.white:C.ink,br:1},{t:b}],{size:11,color:i==1?C.onNavy2:C.ink2,valign:'top'})})});
foot('App screens show sample data. Without SMS access, payments can be added by hand.');

// 11 --------------------------------------------------------------- Revenue
const proj=(f,p)=>{let prev=0;return[1000,20000,200000,500000,1000000].map(n=>{prev=n*f*p+prev*.28;return prev})};
const base=proj(1,.019),low=proj(.25,.007),high=proj(2.5,.03),rs=v=>{const l=v*599/1e5;return l>=100?'₹'+(l/100).toFixed(1)+' crore':l>=10?'₹'+Math.round(l)+' lakh':'₹'+l.toFixed(1)+' lakh'},ppl=v=>v>=1000?(Math.round(v/100)*100).toLocaleString('en-IN'):String(Math.round(v));
console.log('PROJ',[low,base,high].map(a=>a.map(v=>ppl(v)+' '+rs(v)).join(' | ')).join('\n     '));
slide(false,'One simple revenue line: people who pay for Clutch Plus','Revenue is installs, times the share who pay, times 599 rupees, plus renewals. These are projections from stated assumptions. We have no revenue today, and the paid test is what will replace these assumptions with facts.');tag('Appendix: revenue model and projection','What it could earn');
T(.7,1.5,4.2,.34,'What we keep from ₹599 a year',{size:16,bold:1});
[['Customer pays','₹599',C.navy,3.9,0],['GST, 18%','₹91',GREY,.59,3.31],['App store fee, 15%','₹76',GREY,.5,2.81],['We keep','₹431',C.teal,2.81,0]].forEach(([a,b,c,w,off],i)=>{const y=1.98+i*.6;T(.7,y,2.6,.26,a,{size:12,bold:i==0||i==3,color:C.ink2,valign:'middle'});T(3.3,y,1.3,.26,b,{size:13,bold:1,align:'right',valign:'middle'});R(.7+off,y+.29,w,.16,c,{radius:.04,an:['left',i]})});
R(.7,4.55,3.95,2.05,C.muted,{radius:.14});T(.92,4.66,3.5,.28,'What we assume',{size:14,bold:1});
T(.92,4.97,3.6,1.58,[{t:'Installs a year: 1,000, then 20,000, 2 lakh, 5 lakh, 10 lakh',bullet:1},{t:'1.9% of new installs pay',bullet:1},{t:'28% of payers renew each year',bullet:1},{t:'Everyone on the yearly plan',bullet:1}],{size:12,color:C.ink2,valign:'top',gap:3});
R(5.05,1.5,7.65,3.3,C.white,{radius:.16,line:C.hair});T(5.3,1.62,7,.32,'Projected yearly sales, base case',{size:15,bold:1});
R(9.35,1.71,.16,.16,C.navy);T(9.58,1.64,1.35,.3,'New customers',{size:11,color:C.ink2,valign:'middle'});R(11.15,1.71,.16,.16,C.orange);T(11.38,1.64,1.1,.3,'Renewals',{size:11,color:C.ink2,valign:'middle'});
base.forEach((v,i)=>{const x=5.4+i*1.45,ren=i?base[i-1]*.28:0,k=1.58/base[4],hr=ren*k,hn=Math.max(.03,(v-ren)*k),vis=hr>.04,top=4.02-hn-(vis?hr+.02:0);
 R(x+.27,4.02-hn,.7,hn,C.navy,{an:['up',4+i]});if(vis)R(x+.27,top,.7,hr,C.orange,{an:['up',4+i]});
 T(x-.08,top-.31,1.41,.28,rs(v),{size:i==4?15:12,bold:1,align:'center',valign:'middle',an:['fade',4+i]});T(x-.08,4.07,1.41,.26,String(2027+i),{size:12,bold:1,align:'center',valign:'middle'});T(x-.08,4.32,1.41,.26,ppl(v)+' paying',{size:10,color:C.ink3,align:'center',valign:'middle'})});
R(5.35,4.02,7.1,.012,GREY);
R(5.05,5.0,7.65,.4,C.navy,{radius:.07});['Case','Installs in 2029','Share who pay','Sales, 2029','Sales, 2031'].forEach((h,i)=>T(5.25+i*1.5,5.0,1.45,.4,h,{size:11,bold:1,color:C.white,valign:'middle'}));
[['Low','50,000','0.7%',low],['Base','2 lakh','1.9%',base],['High','5 lakh','3%',high]].forEach(([a,b,c,d],i)=>{const y=5.42+i*.39;if(i==1)R(5.05,y,7.65,.38,C.greenBg,{radius:.05});[a,b,c,rs(d[2]),rs(d[4])].forEach((v,j)=>T(5.25+j*1.5,y,1.45,.38,v,{size:12,bold:j==0||i==1,color:j==0||i==1?C.ink:C.ink2,valign:'middle'}))});
foot('Projections, not results: no revenue yet. Sales include GST and store fees; running costs not included. Pay and renewal rates: RevenueCat 2026; 3% is ours.');

// 12 --------------------------------------------------------------- GTM
slide(false,'Go to market: start with card fans, grow by being useful','We do not plan to buy users early. Every bank rule change is a reason to post something useful where card users already talk. Each step has a pass mark, and we only spend more after passing it.');tag('Appendix: go-to-market','How we reach the next queue');
[['1','First 30','Paid test','People with 3+ cards, from TechnoFino and Reddit. No friends or family.','Personal help with setup, and a report of what they could gain.','6 of 30 pay'],['2','First 300','Pilot','Card users who find our posts, through a Google Play test.','Posts that show what each bank change costs, in rupees.','60% finish setup; half of monthly payers renew'],['3','First 3,000','One city','People who use RuPay credit cards on UPI at local shops.','Referrals and shared shop reports, both rewarded with free Plus time.','1,000 shops confirmed by users'],['4','Wider','More cities','Anyone in India with a few cards.','Search pages for each card, creators, Telugu and Hindi.','Cost to win a user stays below what we keep']].forEach(([n,h,s,w,k,g],i)=>{const x=.7+i*3.05;R(x,1.5,2.85,3.75,i==0?C.navy:C.white,{radius:.16,line:i==0?null:C.hair});const c1=i==0?C.white:C.ink,c2=i==0?C.onNavy2:C.ink2;
 T(x+.2,1.62,2.45,.42,h,{size:20,head:1,color:i==0?C.orange:C.ink,valign:'middle'});T(x+.2,2.04,2.45,.26,s,{size:12,color:c2,valign:'middle'});
 [['Who',w],['How',k],['Pass mark',g]].forEach(([a,b],j)=>T(x+.2,2.42+j*.94,2.5,.92,[{t:a,bold:1,color:c1,br:1},{t:b}],{size:12,color:c2,valign:'top'}))});
T(.7,5.42,8,.3,'The loop that brings people in',{size:15,bold:1});
['A bank changes a rule','We post what it costs in rupees','Card users check their own cards','They share the result or invite a friend'].forEach((t,i)=>{const x=.7+i*3.05;R(x,5.82,2.65,.78,i==0?C.orange:C.muted,{radius:.12,an:['fade',i]});T(x+.12,5.82,2.41,.78,t,{size:12,bold:1,color:C.ink,align:'center',valign:'middle',an:['fade',i]});if(i<3)T(x+2.65,5.82,.4,.78,'→',{size:18,bold:1,color:C.ink3,align:'center',valign:'middle',an:['left',i]})});
foot('Plan, not results. Pass marks are our own targets.');

// 13 --------------------------------------------------------------- Competitors
slide(false,'Others are in this space. Here is why we can win','We respect these apps. Zenidhi is the closest and covers more cards than we do today. We read their public pages and did not test every app.');tag('Appendix: competitors','Who else is helping');
const cols=[[.7,1.6],[2.3,2.3],[4.6,3.0],[7.6,2.4],[10.0,2.7]];
R(.7,1.5,12,.42,C.navy,{radius:.08});['App','Best card before paying','Where your data comes from','Checks bank statement','Price'].forEach((h,i)=>T(cols[i][0]+.18,1.5,cols[i][1]-.2,.42,h,{size:12,bold:1,color:C.white,valign:'middle'}));
R(.7,1.97,12,.46,C.greenBg,{radius:.08});
[['Clutch','Yes','Bank SMS and PDFs, on the phone','Yes','Free; ₹599 a year planned'],['Zenidhi','Yes','Bank emails, through Gmail','Yes','Free today'],['SaveSage','Yes','Not stated on its home page','Not stated','Three paid plans'],['PointsFly','Yes','Transaction emails','Not stated','₹399 a month or ₹2,999 a year'],['CRED','Not its main focus','Not compared','Not its main focus','Earns from lending and more']].forEach((r,i)=>{const y=1.97+i*.5;if(i>1)R(.7,y-.02,12,.01,C.hair);r.forEach((v,j)=>T(cols[j][0]+.18,y,cols[j][1]-.2,.46,v,{size:12,bold:j==0||i==0,color:j==0?C.ink:(i==0?C.green:C.ink2),valign:'middle'}))});
T(.7,4.6,12,.34,'Why we can win',{size:17,bold:1});
[['Private by design','No account, no email access, and no server holding your spending.'],['Works at the shop counter','Scan the shop\'s QR, then the bank SMS confirms the payment.'],['Bank changes in rupees','What a new rule costs you, from your own spending. Built; bank data is being added.'],['A shop map, over time','Users can choose to report which shops really earn rewards. Planned for 2028.']].forEach(([h,b],i)=>{const x=.7+i*3.05;R(x,5.0,2.85,1.35,i==0?C.navy:C.white,{radius:.14,line:i==0?null:C.hair});T(x+.18,5.1,2.5,.28,h,{size:13,bold:1,color:i==0?C.orange:C.ink});T(x+.18,5.4,2.52,.9,b,{size:12,color:i==0?C.white:C.ink2,valign:'top'})});
T(.7,6.45,12,.3,[{t:'Where we are behind: ',bold:1,color:C.ink},{t:'Zenidhi covers 186 cards and we cover 69. Adding the big banks\' cards comes first.'}],{size:12,color:C.ink2,valign:'middle'});
foot('From public pages read in December 2026: zenidhi.com, savesage.club, pointsfly.ai, Entrackr. We did not test the apps.');

// ------------------------------------------------------------------ HTML
const esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;');
const html=`<!doctype html><meta charset=utf-8><title>Clutch pitch deck</title><style>
@font-face{font-family:Inter;font-weight:400;src:url(img/Inter-Regular.ttf)}@font-face{font-family:Inter;font-weight:600;src:url(img/Inter-SemiBold.ttf)}@font-face{font-family:Poppins;font-weight:600;src:url(img/Poppins-SemiBold.ttf)}
@page{size:13.333in 7.5in;margin:0}*{box-sizing:border-box;margin:0}body{-webkit-print-color-adjust:exact}
section{position:relative;width:13.333in;height:7.5in;overflow:hidden;break-after:page}section:last-child{break-after:auto}section>*{position:absolute}
.t{display:flex;flex-direction:column;font-family:Inter;line-height:1.28}.h{font-family:Poppins;font-weight:600;line-height:1.15}h1{font-weight:600}</style>`+slides.map((s,n)=>`<section style="background:#${s.dark?C.navy:C.paper}">`+s.els.map((e,i)=>{const b=`left:${e.x}in;top:${e.y}in;width:${e.w}in;height:${e.h}in;`;
  if(e.k=='r')return`<div style="${b}background:#${e.fill};${e.radius?`border-radius:${e.radius}in;`:''}${e.line?`border:1px solid #${e.line}`:''}"></div>`;
  if(e.k=='i')return`<img style="${b}" src="${e.src}" alt="${esc(e.alt)}">`;
  if(e.k=='d'){const q=2*Math.PI*40;return`<svg style="${b}" viewBox="0 0 100 100" role="img" aria-label="${esc(e.alt)}"><circle cx=50 cy=50 r=40 fill=none stroke="#${e.bg}" stroke-width=16 /><circle cx=50 cy=50 r=40 fill=none stroke="#${e.c}" stroke-width=16 stroke-dasharray="${q*e.pct/100} ${q}" transform="rotate(-90 50 50)" /></svg>`}
  const ps=[[]];e.t.forEach((r,j)=>{ps.at(-1).push(r);if((r.br||r.bullet)&&j<e.t.length-1)ps.push([])});
  const inner=ps.map((p,j)=>`<div style="${p[0].bullet?`padding-left:.2in;position:relative;`:''}${e.gap&&j<ps.length-1?`margin-bottom:${e.gap}pt`:''}">${p[0].bullet?'<span style="position:absolute;left:0">•</span>':''}${p.map(r=>`<span style="${r.bold?'font-weight:600;':''}${r.color?`color:#${r.color}`:''}">${r.link?`<a href="${r.link}" style="color:inherit">${esc(r.t)}</a>`:esc(r.t)}</span>`).join('')}</div>`).join('');
  const tag=e.isTitle?'h1':'div';
  return`<${tag} class="t ${e.head?'h':''}" data-s="${n+1}" style="${b}font-size:${e.size}pt;color:#${e.color};text-align:${e.align||'left'};justify-content:${e.valign=='middle'?'center':'flex-start'};${e.bold?'font-weight:600':''}">${inner}</${tag}>`}).join('')+'</section>').join('');
fs.writeFileSync('deck.html',html);
fs.writeFileSync('anim.json',JSON.stringify(slides.map(s=>s.els.map(e=>({k:e.k,an:e.an||null})))));

// ------------------------------------------------------------------ PPTX
(async()=>{const p=new P();p.layout='LAYOUT_WIDE';p.title='Clutch pitch deck';p.theme={headFontFace:'Poppins',bodyFontFace:'Inter'};
for(const [n,bg] of [['LIGHT',C.paper],['DARK',C.navy]])p.defineSlideMaster({title:n,background:{color:bg},objects:[{placeholder:{options:{name:'title',type:'title',x:.7,y:.5,w:11.9,h:.75,margin:0,fontSize:30,bold:true,align:'left',valign:'top',color:n=='DARK'?C.white:C.ink},text:''}}]});
for(const s of slides){const sl=p.addSlide({masterName:s.dark?'DARK':'LIGHT'});if(s.notes)sl.addNotes(s.notes);let k=0;
 for(const e of s.els){const b={x:e.x,y:e.y,w:e.w,h:e.h};k++;
  if(e.k=='r')sl.addShape(e.radius?'roundRect':'rect',{...b,fill:{color:e.fill},line:e.line?{color:e.line,width:.75}:undefined,rectRadius:e.radius||undefined,objectName:'Shape '+k});
  else if(e.k=='d')sl.addChart(p.charts.DOUGHNUT,[{name:e.alt,labels:['Yes','Rest'],values:[e.pct,100-e.pct]}],{...b,holeSize:66,chartColors:[e.c,e.bg],showLegend:false,showTitle:false,showLabel:false,showValue:false,showPercent:false,showLeaderLines:false,dataBorder:{pt:0,color:e.bg},altText:e.alt,layout:{x:.02,y:.02,w:.96,h:.96}});
  else if(e.k=='i')sl.addImage({...b,path:e.src,altText:e.alt,objectName:e.alt});
  else if(e.isTitle)sl.addText(e.t[0].t,{placeholder:'title',...b,fontSize:e.size,bold:true,color:e.color,margin:0,align:'left',valign:'top'});
  else sl.addText(e.t.map((r,j)=>({text:r.t,options:{bold:!!(r.bold||e.bold||e.head),color:r.color||e.color,...(r.link?{hyperlink:{url:r.link}}:{}),...(r.bullet?{bullet:{indent:12},paraSpaceAfter:e.gap||0}:{}),breakLine:!!((r.br||r.bullet)&&j<e.t.length-1)}})),{...b,isTextBox:true,margin:0,fontSize:e.size,...(e.head?{fontFace:'Poppins'}:{}),align:e.align||'left',valign:e.valign||'top',objectName:'Text '+k});
 }}
await p.writeFile({fileName:'out/Clutch-pitch-deck.pptx'});console.log('pptx ok',slides.length)})();
