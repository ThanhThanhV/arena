#!/usr/bin/env python3
"""Xuất Thần Khí Ảo Hóa + tham số nhiệm vụ mở khóa Thần Khí sang original-artifact-skins.json.

TAB_ArtifactTrans (Ifhide = 1), TAB_ArtifactOpen (u_Param / Jump mà original-artifacts.json chưa có),
TAB_Attribute (tên thuộc tính; original-artifacts.json bị để trống tên), TAB_EffectPerfor của từng hình dáng.
TAB_Drop của nhiệm vụ mở khóa gộp thêm vào original-drops.json (chỉ thêm, không sửa dòng có sẵn).
Usage: hvbv_artifact_skin_export.py <apk>/assets/src/data <out-dir>
"""
import glob, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_original_tables import pairs, rows


def main(datadir, outdir):
    t = lambda name: rows(datadir, name)[1]
    perf, skins, attrs = t('TAB_EffectPerfor'), [], {}
    for k, d in sorted(t('TAB_ArtifactTrans').items()):
        if d['Ifhide'] != 1:
            continue
        p = perf[d['EffectPerfor']]
        skins.append({
            'id': k, 'type': d['TransType'], 'hours': d['EffTime'], 'level': d['Level'], 'attrs': pairs(d['u_Attribute']),
            'upCosts': pairs(d['u_Cost']), 'activate': pairs(d['u_ActCost']), 'ret': pairs(d['u_Return']),
            'shape': d['RoleShapesID'], 'icon': d['Icon'], 'iconMini': d['IconMini'], 'name': d['s_TransName'],
            'desc': d['s_TransDes'].replace('%snThuộc', '%s\nThuộc').replace('HóanCó', 'Hóa\nCó'), 'itemId': d['Show'],
            'fx': {'startType': p['StartEffectType'], 'start': p['u_StartEffect'], 'scale': p['StartEffectCorrect'],
                   'flip': p['Start_Flip'], 'hitType': p['HitEffectType'], 'hit': p['u_HitEffect'], 'scene': p['u_SceneEffectId']},
        })
    for k, d in sorted(t('TAB_Attribute').items()):
        attrs[str(k)] = {'name': d.get('s_Describe') or d.get('s_Name'), 'icon': d['Icon'], 'percent': d['Percent']}
    tasks = {str(k): {'params': d['u_Param'], 'jump': d['Jump'], 'dropId': d['Dropid']} for k, d in sorted(t('TAB_ArtifactOpen').items())}
    out = {'schemaVersion': 1, 'attributes': attrs, 'openTasks': tasks, 'skins': skins}
    dump = lambda o: json.dumps(o, ensure_ascii=False, separators=(',', ':'))
    open(os.path.join(outdir, 'original-artifact-skins.json'), 'w', encoding='utf-8', newline='\n').write(dump(out))

    path = os.path.join(outdir, 'original-drops.json')
    raw = open(path, encoding='utf-8').read()
    drops, want, added = json.loads(raw), {x['dropId'] for x in tasks.values()}, 0
    for _, d in sorted(t('TAB_Drop').items()):
        g = str(d['DropID'])
        if d['DropID'] in want and (g not in drops['drops'] or g in getattr(main, 'new', set())):
            main.new = getattr(main, 'new', set()) | {g}
            drops['drops'].setdefault(g, []).append([d['DropGroupID'], d['DropType'], d['DropItemID'], d['MinDropNum'], d['MaxDropNum'], d['Weight']])
            added += 1
    if added:
        open(path, 'w', encoding='utf-8', newline='').write(dump(drops) + ('\n' if raw.endswith('\n') else ''))
    print(len(skins), 'skins', added, 'drop rows', len(raw), '->', os.path.getsize(path))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
