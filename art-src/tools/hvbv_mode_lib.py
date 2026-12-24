"""Phần dùng chung khi xuất một chế độ chơi: quái, kỹ năng và nhóm thưởng được tham chiếu."""
import gzip
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hvbv_original_tables import pairs, rows
from lua2py import load_tab


class Tables:
    def __init__(self, datadir):
        self.dir, self.cache = datadir, {}
        self.skill_raw = load_tab(datadir, 'TAB_Skill')[1]

    def __call__(self, name):
        if name not in self.cache:
            self.cache[name] = rows(self.dir, name)[1]
        return self.cache[name]

    def vip0(self, typ):
        return next(d['u_Configure'][0] for _, d in sorted(self('TAB_Vip').items()) if d['VIPType'] == typ and d['Type'] == 0)

    def monsters(self, ids, table='TAB_Monster'):
        """Trả về (quái theo id, id kỹ năng). Bảng MonsterEX trùng cột với Monster."""
        out, skills, src = {}, set(), self(table)
        for mid in sorted(ids):
            d = src[mid]
            sk = [x for x in (d['u_SkillID'] or []) if isinstance(x, int) and x > 0]
            skills.update(sk)
            if d['NormalAttID']:
                skills.add(d['NormalAttID'])
            out[str(mid)] = {
                'name': d['s_Name'], 'level': d['Level'], 'heroType': d['HeroType'], 'quality': d['Quality'],
                'star': d['InitialStar'], 'race': d['HeroRace'], 'normalAttackId': d['NormalAttID'], 'skillIds': sk,
                'shapeId': d['RoleShapesID'], 'monsterType': d['MonsterType'], 'size': d['Size'],
                'fightValue': d['MonsterFightValue'], 'attributes': {str(a[0]): a[1] for a in pairs(d['u_InitialAttribute'])},
            }
        return out, skills

    def skills(self, ids):
        return {str(x): self.skill_raw[x] for x in sorted(ids) if x in self.skill_raw}

    def show_skill(self, sid):
        d = self('TAB_Skill')[sid]
        return {'id': sid, 'icon': d['Icon'], 'level': d['Level'], 'quality': d['Quality'], 'name': d['s_Name'], 'desc': d['s_Describe']}


def write(path, data):
    text = json.dumps(data, ensure_ascii=False, separators=(',', ':'))
    if path.endswith('.gz'):
        with open(path, 'wb') as raw, gzip.GzipFile('', 'wb', 9, raw, 0) as f:
            f.write(text.encode('utf-8'))
    else:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(text)
    print(os.path.basename(path), os.path.getsize(path))


def merge_drops(t, outdir, want):
    """Thêm các DropID còn thiếu vào original-drops.json, không sửa dòng có sẵn."""
    path = os.path.join(outdir, 'original-drops.json')
    with open(path, encoding='utf-8') as f:
        drops = json.load(f)
    add = {}
    for _, d in sorted(t('TAB_Drop').items()):
        if d['DropID'] in want and str(d['DropID']) not in drops['drops']:
            add.setdefault(str(d['DropID']), []).append([d['DropGroupID'], d['DropType'], d['DropItemID'], d['MinDropNum'],
                                                         d['MaxDropNum'], d['Weight']])
    drops['drops'].update(add)
    write(path, drops)
    print('  drops thêm', len(add), 'thiếu', sorted(want - {int(x) for x in drops['drops']}))


# Kỹ năng vật phẩm của chặng (TAB_Skill 10xx). Số thứ tự là vị trí của số % trong mô tả; số thực là giá trị lấy từ TAB_Effect.
# stats: [(mã thuộc tính, vị trí)], fx: (RunRelicKit.Kind, a, b). Mã 201 / 202: tăng sát thương vật lý / ma pháp.
RELIC_GROUPS = {
    1001: dict(fx=('CLEANSE', 0, 0.0)), 1002: dict(fx=('RECAST_PHYSICAL', 0, 0.0)), 1003: dict(fx=('RECAST_MAGIC', 0, 0.0)),
    1004: dict(fx=('PIERCE', 0, 0.0)), 1006: dict(fx=('REGEN', 1.0, 0)), 1007: dict(fx=('CRIT_PURSUIT', 0, 0.0), target=[2, 1]),
    1008: dict(stats=[(3, 0)]), 1009: dict(stats=[(2, 0)]), 1010: dict(stats=[(5, 0)]), 1011: dict(stats=[(2, 0), (110, 1)]),
    1012: dict(fx=('AMPLIFY', 0, 1)), 1013: dict(fx=('HEALTHY_DAMAGE', 1, 0.0)), 1014: dict(fx=('KILL_HEAL', 0, 0.0)),
    1015: dict(fx=('OPENING_SPEED', 0, 4.0)), 1016: dict(stats=[(2, 0), (112, 1)]), 1017: dict(stats=[(112, 0)]),
    1018: dict(fx=('CRIT_HEAL', 0, 0.0)), 1019: dict(fx=('SHIELD', 0, 0.05)), 1020: dict(fx=('REGEN', 0, 1)),
    1021: dict(fx=('POISON', 0, 1)), 1022: dict(fx=('WEAKEN', 0, 1)), 1023: dict(stats=[(3, 0), (4, 1)]), 1024: dict(stats=[(3, 0)]),
    1025: dict(fx=('VS_CURSED', 0, 1)), 1026: dict(fx=('CURSE', 0, 0.30)), 1027: dict(stats=[(109, 0), (5, 1)]),
    1028: dict(stats=[(108, 0), (103, 1)]), 1029: dict(fx=('STACK_DAMAGE', 0, 0.0)), 1030: dict(fx=('INNER_BLEED', 0, 0.07)),
    1031: dict(fx=('BLEED', 0, 0.15)), 1032: dict(fx=('VS_SLOWED', 0, 0.0)), 1033: dict(fx=('FREEZE', 0, 2.0)),
    1034: dict(stats=[(3, 0)]), 1035: dict(stats=[(202, 0)]), 1036: dict(stats=[(107, 0)]), 1037: dict(stats=[(102, 0), (106, 1)]),
    1038: dict(stats=[(106, 0)]), 1039: dict(stats=[(104, 0)]), 1040: dict(stats=[(5, 0)]), 1041: dict(stats=[(108, 0)]),
    1042: dict(stats=[(111, 0)]), 1043: dict(stats=[(2, 0)]), 1044: dict(stats=[(110, 0)]), 1045: dict(stats=[(108, 0)]),
    1046: dict(stats=[(112, 0)]), 1047: dict(stats=[(5, 0)]), 1048: dict(stats=[(2, 0)]), 1049: dict(stats=[(106, 0)]),
    1050: dict(stats=[(3, 0)]), 1051: dict(stats=[(201, 0)]), 1052: dict(stats=[(102, 0), (106, 1)]), 1053: dict(stats=[(108, 0)]),
}


def relic(t, sid, target):
    """Một vật phẩm của chặng: tên, mô tả gốc và phần máy tính được cho RunRelicKit."""
    import re
    d, g = t('TAB_Skill')[sid], RELIC_GROUPS[sid // 10]
    nums = [round(float(x) / 100, 4) for x in re.findall(r'(\d+(?:\.\d+)?)%', d['s_Describe'])]
    val = lambda x: x if isinstance(x, float) else nums[x]
    out = {'name': d['s_Name'], 'desc': d['s_Describe'], 'icon': d['Icon'], 'target': g.get('target') or (target if target[0] else [0, 0])}
    if 'stats' in g:
        out['stats'] = [[a, val(i)] for a, i in g['stats']]
    if 'fx' in g:
        out['fx'] = [g['fx'][0], val(g['fx'][1]), val(g['fx'][2])]
    return out


def goods(t, group):
    """TAB_Goods của một nhóm: [mã vật phẩm, số lượng, tiền, giá sau giảm, giảm (phần vạn), ô, tỉ lệ, giới hạn mua]."""
    return [[d['ItemID'], d['Num'], d['u_Price'][0], d['u_Price'][1] * d['Discount'] // 10000, d['Discount'], d['ShopPosition'],
             d['Weight'], d['BuyLimit']] for _, d in sorted(t('TAB_Goods').items()) if d['GroupID'] == group]
