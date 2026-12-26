#!/usr/bin/env python3
"""Xuất kịch bản chiến đấu gốc sang original-combat-script.json.

TAB_Skill.s_Script -> TAB_Trigger (điều kiện, tỉ lệ, đích) -> TAB_Buffer (thời hạn, cộng dồn) -> TAB_Effect (trị số).
Phạm vi: kỹ năng chủ động của tướng và dạng biến hình, thẻ Duel Disk, Tiếp Ứng + Linh Sủng, Thẻ Tarot, Máy Dẫn Lực, Thế Thân.
Chỗ bảng và mô tả kỹ năng lệch nhau thì sửa theo mô tả (OVERRIDES, QUY ƯỚC Q62 trong docs/BE_ORIGINAL_AUDIT.md).
Usage: hvbv_combat_script_export.py <apk>/assets/src/data <out-dir>
"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_original_tables import rows

TRANSFORM_GROUPS = {515025, 515195, 515197, 525135, 525137}
RAPHAEL_GROUPS = {635014, 635015, 635016}  # Rimuru: miễn S.Thương khi ở trong sân, hồi sinh và hồi HP + buff từ ô Viện Quân
NARUTO_GROUPS = {515182, 515184}  # Naruto: nội tại chạy đầu hiệp bằng chính script gốc
SPRITE_IDS = range(70000011, 70000104)
SHARE_MARK = 101  # u_Params của đòn chia sát thương: [101, phạm vi]


def main(datadir, outdir):
    t = lambda name: rows(datadir, name)[1]
    skills, triggers, buffers, effects = t('TAB_Skill'), t('TAB_Trigger'), t('TAB_Buffer'), t('TAB_Effect')
    lst = lambda v: [x for x in (v or []) if not isinstance(x, (list, tuple)) or x]
    by_trigger = {}
    for k, d in sorted(triggers.items()):
        by_trigger.setdefault(d['Triggerid'], []).append(d)

    # Kỹ năng chủ động của tướng, quái và Boss: script đã có ở catalog tướng / bảng quái, ở đây chỉ gom phần được tham chiếu
    active = {k: d for k, d in skills.items() if d['Type'] == 2 and d['s_Script'] not in (None, 'null')}

    other = set()
    add = lambda ids: other.update(i for i in ids if i in skills)
    add(k for k, d in skills.items() if d['GroupID'] in TRANSFORM_GROUPS)
    for d in t('TAB_DuelCard').values():
        add(p[1] for p in lst(d['u_Skill']))
    hearten = {d[c] for d in t('TAB_Hearten').values() for c in ('Skill', 'CombinationSkill') if d[c]}
    add(k for k, d in skills.items() if d['GroupID'] in hearten)
    add(SPRITE_IDS)
    add(k for k, d in skills.items() if d['GroupID'] in RAPHAEL_GROUPS)
    add(k for k, d in skills.items() if d['GroupID'] in NARUTO_GROUPS)
    add(s for d in t('TAB_TotemGrade').values() for s in lst(d['u_Skill']))
    orbment = {d['SkillGroup'] for d in t('TAB_OrbmentSkill').values()}
    add(k for k, d in skills.items() if d['GroupID'] in orbment)
    add(s for d in t('TAB_StandGrade').values() for s in lst(d['u_Skill']))

    # ---- Sửa theo mô tả ----
    desc = lambda g, lv: next(d['s_Describe'] for d in skills.values() if d['GroupID'] == g and d['Level'] == lv)
    num = lambda text, rx: float(re.search(rx, text.lower()).group(1).replace(',', '.'))
    P = r'(\d+(?:[.,]\d+)?)\s*%'
    levels = lambda g: sorted(d['Level'] for d in skills.values() if d['GroupID'] == g)
    trig_ids = lambda g, lv: [int(x) for d in skills.values() if d['GroupID'] == g and d['Level'] == lv
                              for x in re.findall(r'&(\d+)', d['s_Script'])]
    done = set()

    def odds(g, rx, n=0, only=None):
        for lv in levels(g):
            if only and lv not in only: continue
            for tid in trig_ids(g, lv):
                by_trigger[tid][n]['Odds'] = num(desc(g, lv), rx); done.add(tid)

    def last(ids, turns):
        for i in ids:
            if i in buffers: buffers[i] = dict(buffers[i], LastTime=turns)

    odds(114071, P + r' (?:tỉ lệ )?kèm trạng thái')                       # 2B: tỉ lệ Phá Giáp
    odds(435011, r'có ' + P + r' kèm trạng thái \{khiêu khích')           # Valkyrie
    odds(524041, r'thương ma pháp, ' + P, 0)  # Shinsuke
    for lv in levels(525131):                                              # Orochi: tỉ lệ Lời Nguyền
        for row in by_trigger[trig_ids(525131, lv)[0]]:
            if '?' in row['s_Script']: row['Odds'] = num(desc(525131, lv), P + r' tỉ lệ kèm \{lời nguyền')
    for lv in levels(225151):                                              # Shana: ngưỡng 60% HP
        for row in by_trigger[trig_ids(225151, lv)[0]]:
            if row['ParamType'] == 8: row['u_ParamValue'] = [int(num(desc(225151, lv), r'hp trên ' + P)), 0]
    for lv in levels(135091):                                              # Maple: {21,1} là "chậm hơn", ngược với Angemon / Krato
        for row in by_trigger[trig_ids(135091, lv)[0]]:
            if row['ParamType'] == 7: row['u_ParamValue'] = [21, 1 - row['u_ParamValue'][1]]
    for lv in levels(515091):                                              # Sesshomaru: mỗi debuff trên mục tiêu +5% sát thương chiêu này
        if 'sát thương kỹ năng tăng' not in desc(515091, lv).lower(): continue
        new = int('515091%d9' % lv)
        effects[new] = dict(effects[52513321], FixedValue=int(num(desc(515091, lv), r'sát thương kỹ năng tăng ' + P) * 100))
        buffers[new] = dict(buffers[52513321], s_Script='#%d' % new)
        rows_ = by_trigger[trig_ids(515091, lv)[0]]
        base = next(r for r in rows_ if (r['u_Type'] or [0])[0] == 2)
        rows_[:] = [r for r in rows_ if (r['u_Type'] or [0])[0] != 4] + [
            dict(base, ParamType=16, u_ParamValue=[2, n], TargetType=1, OddsType=0, Odds=100, s_Script='?%d' % new) for n in range(1, 11)]
    row = by_trigger[trig_ids(115143, 1)[0]][0]; row['u_ParamValue'] = [30, 1]           # Saitama Lv.1
    for i, d in effects.items():
        s = str(i)
        if s.startswith('525011') and d['Type'] == 49 or s in ('52501411',):
            d['u_ParamVal1'] = [1, 1, 19, 3000]                              # Meliodas: 30% công (Q29)
        if s.startswith('525011') is False and re.fullmatch(r'52501[1-4]\d\d', s) and d['Type'] == 49:
            d['u_ParamVal1'] = [1, 1, 19, 3000]
        if s in ('31406111',): d['FixedValue'] = 3000                        # Ikki: +30% bạo kích
        if s in ('42509121',): d['u_ParamVal1'] = [2, 1, 3, 3000]            # Kurumi Lv.2
        if s in ('44507111',): d['u_ParamVal1'] = [2, 1, 4, 4000]            # Athena Lv.1
    # Iori 515153: mô tả +10% / +15% / +20% bạo kích, bảng cho mọi cấp chung buffer 51515310 (20%) -> tách buffer riêng cho Lv.1, Lv.2.
    # Script của tướng nằm ở catalog tướng nên ghi bản sửa vào scriptFixes, CombatScript.program tự thay.
    fixes = {}
    for lv in (1, 2):
        new = 515153100 + lv
        effects[new] = dict(effects[51515311], FixedValue=int(num(desc(515153, lv), r'tăng ' + P + r' bạo kích') * 100))
        buffers[new] = dict(buffers[51515310], s_Script='#%d' % new)
        old = next(d['s_Script'] for d in skills.values() if d['GroupID'] == 515153 and d['Level'] == lv)
        fixes[old] = old.replace('?51515310', '?%d' % new)
    for lv in levels(525103):                                              # Kuroki Gai: Thiêu Đốt của chính anh ta là Type 21, bảng ghi 23
        for row in by_trigger[trig_ids(525103, lv)[0]]:
            if row['ParamType'] == 1 and row['u_ParamValue'] == [23]: row['u_ParamValue'] = [21]
    odds(125151, P + r' tỉ lệ kèm', 0, {1, 2})                             # Angemon: 60 / 80% Cấm Trị Liệu, bảng ghi 100
    for lv in levels(345091):                                              # Tsunade: sát thương phải chịu 30 -> 40% theo mô tả, bảng dừng ở 35%
        m = re.search(r'phải chịu tăng ' + P, desc(345091, lv).lower())
        i = int('345091%d1' % lv)
        if m and i in effects and effects[i]['Type'] == 58: effects[i]['FixedValue'] = int(float(m.group(1).replace(',', '.')) * 100)
    for lv in levels(445081):                                              # Madoka: mô tả +15% trị liệu mỗi Ấn Ký Linh Hồn, bảng ghi 10%
        m = re.search(r'tăng ' + P + r' hiệu quả trị liệu', desc(445081, lv).lower())
        i = int('445081%d4' % lv)
        if m and i in effects: effects[i]['FixedValue'] = int(float(m.group(1).replace(',', '.')) * 100)
    for lv in levels(525133):                                              # Orochi: bạo kích theo cấp
        i = int('525133%d1' % lv)
        if i in effects and effects[i]['Type'] == 29:
            effects[i]['FixedValue'] = int(num(desc(525133, lv), P + r' tỉ lệ bạo kích') * 100)
    for g, base in ((445073, '445073'), (545141, '545141')):               # Athena / Inori: % công theo cấp
        for lv in levels(g):
            i = int('%s%d1' % (base, lv))
            if i in effects and effects[i]['Type'] == 3:
                m = re.search(r'tăng ' + P + r' lực công', desc(g, lv).lower())
                if m: effects[i]['u_ParamVal1'] = [2, 1, 3, int(float(m.group(1).replace(',', '.')) * 100)]
    # Hệ số đòn chính / lượng hồi ghi trong mô tả khác ParamVal1 (report_1089: Hades gây đúng 245% như mô tả, bảng ghi 222%)
    main_dmg = r'^[^%]*?' + P
    def coef(g, rx, only=None, kinds=(0, 1)):
        for d in [d for d in skills.values() if d['GroupID'] == g and (not only or d['Level'] in only)]:
            ids = [int(x) for x in re.findall(r'#(\d+)', d['s_Script']) if effects[int(x)]['Type'] in kinds]
            m = re.search(rx, d['s_Describe'].lower())
            v = effects[ids[0]]['u_ParamVal1']
            effects[ids[0]] = dict(effects[ids[0]], u_ParamVal1=[*v[:3], int(round(float(m.group(1).replace(',', '.')) * 100))])
    for g in (225151, 225153, 515071, 615031, 645021): coef(g, main_dmg)
    coef(115133, main_dmg, {2}); coef(325151, main_dmg, {1, 2}); coef(414033, main_dmg)
    coef(415181, main_dmg, {5}); coef(525131, main_dmg, {1}); coef(635011, main_dmg, {6, 7, 8})
    for g in (445073, 545141): coef(g, r'bằng ' + P, None, (2,))
    coef(545183, r'bằng ' + P, {6}, (2,))
    # "Tổng N%, mỗi mục tiêu không vượt quá M%": ghi thẳng tổng và trần vào hiệu ứng, bỏ TAB_Effect Type 101
    for g, rx, cap in ((515021, main_dmg, r'vượt quá ' + P), (515025, main_dmg, r'vượt quá ' + P), (425023, main_dmg, None)):
        coef(g, rx)
        for d in [d for d in skills.values() if d['GroupID'] == g]:
            i = next(int(x) for x in re.findall(r'#(\d+)', d['s_Script']) if effects[int(x)]['Type'] in (0, 1))
            effects[i] = dict(effects[i], u_ParamVal2=[1, 1, 19, int(num(d['s_Describe'], cap) * 100) if cap else 40000],
                              u_Params=[SHARE_MARK, 1 if g == 425023 else 2])  # tham số 3 của Type 101: 1 = mọi địch, 2 = cùng hàng dọc
    last([b for b, d in buffers.items() if str(b).startswith(('345091', '435131')) and d['LastTime'] == 3], 2)
    for lv in levels(524043):                                              # Shinsuke: bảng thiếu phần "thêm 7% HP tối đa, không quá 20 lần công"
        m = re.search(r'bằng ' + P + r' hp tối đa \(không vượt quá (\d+) lần', desc(524043, lv).lower())
        if not m: continue
        effects[52404319] = dict(effects[52513131], u_ParamVal1=[2, 1, 18, int(float(m.group(1)) * 100)],
                                 u_ParamVal2=[1, 1, 19, int(m.group(2)) * 10000])
        tid = trig_ids(524043, lv)[0]
        if not any('#52404319' in r['s_Script'] for r in by_trigger[tid]):
            by_trigger[tid].append(dict(by_trigger[tid][0], u_Type=[41, 1], ParamType=0, u_ParamValue=[], TargetType=1,
                                        OddsType=0, Odds=100, s_Script='#52404319'))
    last([b for b, d in buffers.items() if str(b).startswith('635011') and d['Type'] == 22], 2)  # Rimuru: choáng 2 lượt
    for lv in levels(515093):                                              # Sesshomaru: trảm sát không quá 4 lần công
        m = re.search(r'không quá (\d+) lần', desc(515093, lv))
        for i, d in effects.items():
            if m and str(i).startswith('515093%d' % lv) and d['Type'] == 107:
                d['u_ParamVal2'] = [1, 1, 19, int(m.group(1)) * 10000]
    last([b for b in buffers if str(b).startswith('24406110')], 2)          # Lina
    last([b for b in buffers if str(b).startswith('435171')], 3)            # Asuka: 3 lượt
    last([b for b, d in buffers.items() if str(b).startswith('525013') and d['Type'] == 22], 1)  # Meliodas
    for b in list(buffers):
        if str(b).startswith('324041') and buffers[b]['Type'] == 21:        # Ace: 2 lượt, như mọi Mất HP khác
            buffers[b] = dict(buffers[b], LastTime=2, IsShow=1, CoexistType=2, u_OverValue=[])

    for lv in (1, 2):                                                      # Naruto: bỏ qua 10% / 20% thủ, bảng ghi 30% ở mọi cấp
        i = int('515181%d1' % lv)
        if i in effects: effects[i]['u_ParamVal1'] = [2, 1, 4, int(num(desc(515181, lv), r'bỏ qua ' + P) * 100)]
    if 51518411 in effects:                                                # Naruto Lv.1: 8% hút HP (bảng 5%), đồng đội chưa có phần được trị liệu
        effects[51518411]['u_Params'] = [int(num(desc(515184, 1), P + r' hút hp') * 100)]
        effects[51518415]['FixedValue'] = 0

    # Thẻ Duel Disk, Thế Thân, Máy Dẫn Lực
    group = lambda sid: skills[sid]['GroupID']
    coef(group(121311), main_dmg)                                          # Venom Vamdemon: bảng ghi 122%, mô tả 255%
    effects[1214111] = dict(effects[1214111], FixedValue=2000)               # Silent Paladin: hồi gấp 1,2 lần, không phải 1,25
    effects[1234123] = dict(effects[1234123], u_ParamVal1=[1, 1, 19, 26300])
    for tid, n in ((1234112, 20), (1234113, 20), (1234114, 20), (1234150, 40)): by_trigger[tid][0]['Odds'] = n
    effects[1232111] = dict(effects[1232111], FixedValue=500)                # Kaminote: +5% cho mỗi debuff, bảng xét tới 5 debuff
    buffers[1232110] = dict(buffers[1232110], CoexistType=5, CoexistValue=5)
    last(range(1224110, 1224151, 10), 2)                                   # Sage's Stone: kháng bạo 2 lượt, bảng ghi 99
    last([1213111] + list(range(1213110, 1213151, 10)), 1)                 # Venom Vamdemon: 1 lượt
    last([1240121], 1)                                                     # Cao Năng Khí Tức: Cấm Trị Liệu 1 lượt
    effects[123509042] = dict(effects[123509042], FixedValue=500)            # Star Platinum bậc 4: chịu thêm 5%
    for g, rx in ((1810202, r'sẽ có ' + P), (1810203, None), (1810303, r'có ' + P + ' tỉ lệ'), (1810304, r'có ' + P + ' kèm')):
        for lv in levels(g):
            tid = int('%d%d1' % (g, lv))
            for row in by_trigger[tid]: row['Odds'] = num(desc(g, lv), rx) if rx else 100

    # ---- Gom phần được tham chiếu ----
    out_t, out_b, out_e, missing = {}, {}, {}, set()

    def walk(script):
        for sym, i in re.findall(r'([#?&])(\d+)', script or ''):
            i = int(i)
            if sym == '#':
                if i not in effects: missing.add('#%d' % i); continue
                d = effects[i]
                out_e[i] = [d['Type'], lst(d['u_ParamVal1']), d['FixedValue'], lst(d['u_ParamVal2']), lst(d['u_Params'])]
            elif sym == '?':
                if i in out_b: continue
                if i not in buffers: missing.add('?%d' % i); continue
                d = buffers[i]
                over = [o[0] for o in lst(d['u_OverValue']) if isinstance(o, (list, tuple)) and o]
                out_b[i] = [d['IsShow'], d['s_Show'], d['Flag'], d['Type'], d['LastTime'], d['BuffIcon'],
                            d['CoexistType'], d['CoexistValue'], d['s_Script'], over]
                walk(d['s_Script'])
            else:
                if i in out_t: continue
                if i not in by_trigger: missing.add('&%d' % i); continue
                out_t[i] = [[lst(d['u_Type']), d['ParamType'], lst(d['u_ParamValue']), d['TargetType'], d['OddsType'],
                             d['Odds'], d['s_Script']] for d in by_trigger[i]]
                for d in by_trigger[i]: walk(d['s_Script'])

    for d in active.values(): walk(d['s_Script'])
    for script in fixes.values(): walk(script)
    sk = {}
    for i in sorted(other):
        d = skills[i]
        walk(d['s_Script'])
        sk[i] = [d['GroupID'], d['Level'], d['s_Name'], d['Icon'], d['s_Describe'],
                 '' if d['s_Script'] in (None, 'null') else d['s_Script'], d['CoolDown'], d['StartRound'], d['HurtType']]
    cards = {k: [p[1] for p in lst(d['u_Skill'])] for k, d in sorted(t('TAB_DuelCard').items())}
    levels_ = {}
    for d in t('TAB_OrbmentSkill').values(): levels_.setdefault(d['SkillGroup'], []).append([d['Level'], *d['u_TotalLevel']])
    out = {'schemaVersion': 1, 'sourceFiles': ['TAB_Skill', 'TAB_Trigger', 'TAB_Buffer', 'TAB_Effect'],
           'scriptFixes': fixes, 'cards': cards, 'orbmentLevels': levels_, 'skills': sk, 'triggers': out_t, 'buffers': out_b, 'effects': out_e}
    path = os.path.join(outdir, 'original-combat-script.json')
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))
    print('active', len(active), 'other', len(sk), 'trigger', len(out_t), 'buffer', len(out_b), 'effect', len(out_e),
          'missing', sorted(missing), os.path.getsize(path))


if __name__ == '__main__':
    main(*sys.argv[1:3])
