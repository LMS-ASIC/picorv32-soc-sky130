"""Verify the pinned batch ECO against the trial DEF and three extracted SPEFs."""
import re,sys
from pathlib import Path

def read_nets(p):
    data=p.read_text().split('\nNETS ')[1].split('END NETS')[0]
    return {s.split()[0]:s for s in data.split('\n    - ')[1:]}

def check(root, out):
    old=read_nets(root/'41-jump01853/jump.def')
    new=read_nets(out/'41-jump_batch/jump.def')
    targets=set('_03012_ _02326_ _03677_ _02270_ _02004_ net532 _05318_ net436 net209 net172 net1 net3 net700'.split())
    targets.add(r'u_cpu.reg_out\[27\]')
    if old.keys()!=new.keys() or {n for n in old if new[n]!=old[n]}!=targets:
        raise ValueError('Unexpected changes outside the 14 nets')
    rows=['corner\tnet\tpins\tadded_vias\tresistive_path']
    for corner in ('min','nom','max'):
        text=next(out.glob('50-*/'+corner+'/*.spef')).read_text()
        names={k:v.replace('\\','') for k,v in re.findall(r'^(\*\d+)\s+(\S+)$',text.split('*D_NET')[0],re.M)}
        ids={v:k for k,v in names.items()}
        for n in sorted(targets):
            orig=old[n].split('+ USE')[0]
            delta=new[n].count('_PR')-old[n].count('_PR')
            if new[n].split('+ USE')[0]!=orig or delta!=(4 if n=='net532' else 2):
                raise ValueError(n+' DEF mismatch')
            chunk=text.split('*D_NET '+ids[n.replace('\\','')]+' ',1)[1].split('*END')[0]
            pins=re.findall(r'^\*I (\S+)',chunk,re.M)
            expected=set(re.findall(r'\( (\S+) (\S+) \)',orig))
            if {(names[k],p) for k,p in (z.split(':') for z in pins)}!=expected:
                raise ValueError(n+' SPEF endpoint mismatch')
            reached={pins[0]}
            edges=[line.split()[1:3] for line in chunk.split('*RES')[1].splitlines() if line.strip()]
            for _ in edges:
                for u,v in edges:
                    if u in reached or v in reached:
                        reached.update([u,v])
            if not reached.issuperset(pins):
                raise ValueError(n+' disconnected SPEF')
            rows.append(f'{corner}\t{n}\t{len(pins)}\t{delta}\tPASS')
    (out/'batch_connectivity.tsv').write_text('\n'.join(rows)+'\n')

if __name__=='__main__':
    check(*map(Path,sys.argv[1:]))
