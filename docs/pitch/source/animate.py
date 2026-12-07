"""Adds entrance animations (they play by themselves) and a fade between slides to the PPTX, and drops ZIP folder entries."""
import json,re,zipfile,shutil
F='out/Clutch-pitch-deck.pptx'; plan=json.load(open('anim.json'))
FX={'up':(22,4,'wipe(down)'),'left':(22,8,'wipe(left)'),'fade':(10,0,'fade')}; DUR=450
def timing(items):
    n=[2]
    def nid(): n[0]+=1; return n[0]
    outer=nid(); body=''; bld=''
    for t,g in enumerate(sorted({a[1] for _,_,a in items})):
        inner=''; gid=nid()
        for q,(sid,k,(fx,_)) in enumerate([i for i in items if i[2][1]==g]):
            pid,sub,flt=FX[fx]; tgt=f'<p:tgtEl><p:spTgt spid="{sid}"/></p:tgtEl>'
            e,a,b=nid(),nid(),nid()
            inner+=(f'<p:par><p:cTn id="{e}" presetID="{pid}" presetClass="entr" presetSubtype="{sub}" fill="hold" grpId="0" nodeType="{"withEffect" if q else "afterEffect"}"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst>'
              f'<p:set><p:cBhvr><p:cTn id="{a}" dur="1" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst></p:cTn>{tgt}<p:attrNameLst><p:attrName>style.visibility</p:attrName></p:attrNameLst></p:cBhvr><p:to><p:strVal val="visible"/></p:to></p:set>'
              f'<p:animEffect transition="in" filter="{flt}"><p:cBhvr><p:cTn id="{b}" dur="{DUR}"/>{tgt}</p:cBhvr></p:animEffect></p:childTnLst></p:cTn></p:par>')
            bld+={'d':f'<p:bldGraphic spid="{sid}" grpId="0"><p:bldAsOne/></p:bldGraphic>','r':f'<p:bldP spid="{sid}" grpId="0" animBg="1"/>','t':f'<p:bldP spid="{sid}" grpId="0"/>'}[k]
        body+=f'<p:par><p:cTn id="{gid}" fill="hold"><p:stCondLst><p:cond delay="{t*DUR}"/></p:stCondLst><p:childTnLst>{inner}</p:childTnLst></p:cTn></p:par>'
    nav=lambda t,e:f'<p:{t}CondLst><p:cond evt="{e}" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:{t}CondLst>'
    return ('<p:timing><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst><p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst>'
      f'<p:par><p:cTn id="{outer}" fill="hold"><p:stCondLst><p:cond delay="indefinite"/><p:cond evt="onBegin" delay="0"><p:tn val="2"/></p:cond></p:stCondLst><p:childTnLst>{body}</p:childTnLst></p:cTn></p:par>'
      f'</p:childTnLst></p:cTn>{nav("prev","onPrev")}{nav("next","onNext")}</p:seq></p:childTnLst></p:cTn></p:par></p:tnLst><p:bldLst>{bld}</p:bldLst></p:timing>')
TAG={'r':'sp','t':'sp','i':'pic','d':'graphicFrame'}; done=0
with zipfile.ZipFile(F) as i, zipfile.ZipFile(F+'.n','w',zipfile.ZIP_DEFLATED) as o:
    for z in i.infolist():
        if z.is_dir(): continue
        data=i.read(z); m=re.fullmatch(r'ppt/slides/slide(\d+)\.xml',z.filename)
        if m:
            x=data.decode(); els=plan[int(m[1])-1]
            assert '<p:timing' not in x, 'already animated'
            got=re.findall(r'<p:(sp|pic|graphicFrame)(?:\s[^>]*)?>.*?<p:cNvPr id="(\d+)"',x,re.S)
            assert [g[0] for g in got]==[TAG[e['k']] for e in els],(z.filename,len(got),len(els))
            assert len({g[1] for g in got})==len(got),('duplicate ids',z.filename)
            items=[(g[1],e['k'],e['an']) for g,e in zip(got,els) if e['an']]; done+=len(items)
            x=x.replace('</p:sld>','<p:transition spd="med"><p:fade/></p:transition>'+(timing(items) if items else '')+'</p:sld>'); data=x.encode()
        if re.fullmatch(r'ppt/charts/chart\d+\.xml',z.filename):  # pptxgenjs always turns these labels on for doughnuts
            data=re.sub(rb'<c:show(CatName|Percent|Val|SerName|LegendKey|LeaderLines)\s+val="1"/>',rb'<c:show\1 val="0"/>',data)
        o.writestr(z.filename,data)
shutil.move(F+'.n',F); print('animated objects:',done)
