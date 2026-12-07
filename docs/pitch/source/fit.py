import subprocess,glob,re,os,html
h=open('deck.html').read()
js='''<script>addEventListener("load",()=>document.fonts.ready.then(()=>{const a=[...document.querySelectorAll(".t")];const o=a.filter(e=>e.scrollHeight>e.clientHeight+2||e.scrollWidth>e.clientWidth+2).map(e=>"s"+e.dataset.s+" +"+(e.scrollHeight-e.clientHeight)+"px: "+e.textContent.slice(0,60));document.title="FIT checked "+a.length+" @@"+o.join("@@")}))</script>'''
open('chk.html','w').write(h.replace('</style>','</style>'+js,1))
b=glob.glob(os.path.expanduser('~/.cache/ms-playwright/chromium_headless_shell-1254/*/chrome-headless-shell'))[0]
d=subprocess.run([b,'--no-sandbox','--allow-file-access-from-files','--virtual-time-budget=4000','--dump-dom','file://'+os.path.abspath('chk.html')],capture_output=True,text=True).stdout
m=re.search(r'<title>(.*?)</title>',d,re.S);print(html.unescape(m.group(1)).replace('@@','\n'))
