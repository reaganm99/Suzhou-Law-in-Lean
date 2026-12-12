"""Extract explicit scalar bounds from one Chinese legislative phrase, in order.

Each record has the exact source substring, a comparison on the measured
quantity, an exact reduced rational, and its unit.  Percentages, per-mille,
and shares are dimensionless (unit "").  万 and 亿 scale the number, 个 before
a time unit is a classifier.  Values in distinct units are never converted.
A shared-unit range (三至五年) gives two bounds with the same intact source.

These are local comparisons only. Subject, denominator population, calendar
rules, choice of time origin, negation over a clause, exceptions, and the
connectives between bounds are left to the surrounding formalization.
Intentionally omit dates and clock times, bare ordinals/ranks, ambiguous
abbreviations, most unqualified counts, and vague periods (e.g. 数日).
"""
from fractions import Fraction
import re

_DIGITS = "零一二三四五六七八九"
_TRANS = str.maketrans("〇两０１２３４５６７８９．", "零二0123456789.")
_SMALL = {"十": 10, "百": 100, "千": 1000}
_HEAD = r"半零〇一二两三四五六七八九十百千万亿0-9０-９"
_NUMCH = _HEAD + r"点.．"
_NUM = rf"[{_HEAD}][{_NUMCH}]*"
# A few words such as 千瓦 may begin with a numeral. Prefer the whole unit.
_UNIT = (r"工作日|自然日|交易日|记分周期|任期|周岁|小时|分钟|秒钟|星期|季度|学年|学期|学时|课时|"
         r"平方公里|平方千米|平方米|平方厘米|平方毫米|立方米|立方厘米|"
         r"千瓦时|千瓦|千克|千米|公顷|公里|毫米|厘米|分米|公斤|毫升|毫克|"
         r"人次|车次|车位|车道|床位|元|倍|日|天|周|月|年|岁|秒|亩|米|升|吨|克|分(?!之)|"
         r"人|名|具|间|户|层|辆|座|处|只|套|家|件|所|部|次|个|艘|台|份|种")
_QUANTITY = (rf"(?:{_NUM}(?:分之|比){_NUM}|(?<!超)过半数|半数|一半|"
             rf"[{_HEAD}][{_NUMCH}]*?(?:[%％‰]|个?(?:{_UNIT})))")
_START = rf"(?<![第约近几每余~～+负{_HEAD}-])(?<![0-9０-９][,.，．])"
# 每三至五年 is an interval; 每百户 alone is a denominator.
_RANGE = re.compile(rf"(?<![第约近几~～+负{_HEAD}-])(?<![0-9０-９][,.，．])(?P<a>{_QUANTITY}|{_NUM})(?:至|到|—|～|~|-)(?P<b>{_QUANTITY})")
_VALUE = re.compile(_START + _QUANTITY)
_WITH_UNIT = re.compile(rf"([{_NUMCH}]+?)(?:个)?({_UNIT})$")
_COMPS = {
    "le": ("不得超过","不得超出","不得多于","不得高于","不得大于","不得长于",
           "不应超过","不能超过","未超过","不超过","不超出","不高于","不大于",
           "不多于","不长于","小于或者等于","小于或等于","小于等于",
           "至多","最多","最高为","最高不得超过","最长为","最长不超过","≤","<="),
    "ge": ("不得低于","不得少于","不得小于","不得短于","不得不足","不应少于",
           "不应低于","不小于","不低于","不少于","不短于","大于或者等于",
           "大于或等于","大于等于","达到或者超过","达到或超过","至少","最低为",
           "最少为","已满","年满","满","达到","≥",">="),
    "gt": ("大于","多于","高于","超过","超出",">"),
    "lt": ("未达到","未满","不满","不足","不到","小于","低于","少于","短于","<"),
    "eq": ("等于","恰好为","恰为","="),
}
_OP = {t:k for k,v in _COMPS.items() for t in v}
_OP_PATTERN = "|".join(re.escape(k) for k in sorted(_OP, key=len, reverse=True))
_PREFIX = re.compile(rf"(?P<op>{_OP_PATTERN})$")
# Comparators may precede the explicit reference base of a proportion.
_RATIO = re.compile(rf"(?P<op>{_OP_PATTERN})(?:[\u4e00-\u9fff]{{0,20}}?(?:面积|人数|金额|标准|型深|宽度|人员|成员|总数|年限|收入|价款|造价|所得|总额|数量)的?)$")
_AT_LEAST = re.compile(r"至少(?:有|设置|建设|配备|安排|保存|保留|召开|公告|举行|开展|进行|组织|组织本单位从业人员开展|每(?:[一二两三四五六七八九十]+年|季度)(?:组织|召开|开展|组织适龄妇女进行))$")
_SUFFIX = re.compile(r"(?:及?以上|及?以下|以内|范围内|之内|内)")
_EQUAL_BEFORE = re.compile(r"(?:期限|有效期|任期|年限|间隔|时限|时间|时长|金额|罚款|比例|标准|数量|人数|面积|高度|宽度|长度|距离|直径|容量|速度|收费|限额)(?:应当|应)?为$|(?:公示|延长|两侧各)$")
_FIXED_AFTER = re.compile(r"(?:的)?(?:罚款|票款|加收|计量|计算|预先保护期限)")
_NOT_DIRECT = re.compile(r"(?:不|未|不得|禁止|严禁|并非|不应|没有|无须|无需|不予)$")
_TIME = {"年","月","日","天","周","工作日","自然日","小时","分钟","秒","周岁","岁","星期","季度","任期","记分周期"}
_CN_DEC = str.maketrans(_DIGITS, "0123456789")


def _number(s):
    """Strict decimal / descending Chinese magnitudes. Reject ambiguous tails."""
    s = s.translate(_TRANS)
    if s == "半":
        return Fraction(1, 2)
    if not s or len(s) > 32:
        raise ValueError
    for marker, scale in (("亿", 10**8), ("万", 10**4)):
        if marker in s:
            a, b = s.split(marker, 1)
            if marker in b or not a or (b and len(b) == 1):
                raise ValueError
            n = _number(a)
            tail = _number(b) if b else 0
            if tail >= scale:
                raise ValueError
            return scale * n + tail
    if re.fullmatch(r"[0-9]+(?:\.[0-9]+)?", s):
        return Fraction(s)
    if "点" in s:
        a, b = s.split("点", 1)
        if not b or not all(c in _DIGITS for c in b):
            raise ValueError
        return _number(a) + Fraction(int(b.translate(_CN_DEC)), 10**len(b))
    if s == "零":
        return Fraction(0)
    n, last, pending, zero = 0, 10000, None, False
    for i, c in enumerate(s):
        if c == "零":
            if pending is not None or zero:
                raise ValueError
            zero = True
        elif c in _DIGITS:
            if pending is not None:
                raise ValueError
            pending = _DIGITS.index(c)
        elif c in _SMALL:
            scale = _SMALL[c]
            if scale >= last or (pending is None and i):
                raise ValueError
            n += (pending or 1) * scale
            last, pending, zero = scale, None, False
        else:
            raise ValueError
    if (zero and pending is None) or (n and pending and last > 10 and not zero):
        raise ValueError
    return Fraction(n + (pending or 0))


def _parse(raw):
    if raw in ("过半数","半数","一半"):
        return Fraction(1, 2), ""
    if "比" in raw:
        num, den = raw.split("比", 1)
        return _number(num) / _number(den), ""
    if "分之" in raw:
        den, num = raw.split("分之", 1)
        d = {"百":100, "千":1000, "万":10000}.get(den)
        return _number(num) / (d or _number(den)), ""
    if raw.endswith(("%","％","‰")):
        return _number(raw[:-1]) / (1000 if raw[-1] == "‰" else 100), ""
    m = _WITH_UNIT.fullmatch(raw)
    if not m:
        raise ValueError
    return _number(m[1]), m[2]


def _date_or_ordinal(s, i, j, unit, n):
    if unit == "年" and (n >= 1000 or s[j:].startswith(("度","级"))):
        return True
    if unit in ("月","日") and (re.search(rf"{_NUM}(?:年|月)$",s[:i]) or
                             re.match(rf"{_NUM}日", s[j:]) or
                             (unit == "月" and "个月" not in s[i:j])):
        return True
    if unit == "次" and s[j:].startswith("性"):
        return True
    return False


def _record(raw, op, n, unit):
    return raw, op, n.numerator, n.denominator, unit


def extract(s: str) -> list[tuple[str, str, int, int, str]]:
    """Return explicit comparisons in source order, preserving repeated spans."""
    # Ignore typographic spaces, then restore original slices by index.
    pos = [i for i,c in enumerate(s) if not c.isspace() and c != "\u200b"]
    t = "".join(s[i] for i in pos)
    def span(i,j):
        return s[pos[i]:pos[j-1]+1]
    out, occupied = [], []
    for m in _RANGE.finditer(t):
        i,j = m.span()
        a,b = m["a"],m["b"]
        occupied.append((i,j))
        try:
            nb,ub = _parse(b)
            shared = re.fullmatch(_NUM, a) is not None
            if shared:
                # Omitted magnitude or percentage scale is often ambiguous.
                if not ub or (re.search(r"[万亿]",b) and not re.search(r"[万亿]",a)):
                    continue
                na,ua = _number(a),ub
            else:
                na,ua = _parse(a)
            if ua != ub or na > nb or _date_or_ordinal(t,i,m.end("a"),ua,na) or _date_or_ordinal(t,m.start("b"),j,ub,nb):
                continue
            if _PREFIX.search(t[:i]) or _SUFFIX.match(t[j:]):
                continue
            out.append((i,_record(span(i,j if shared else m.end("a")), "ge",na,ua)))
            out.append((i,_record(span(i if shared else m.start("b"),j), "le",nb,ub)))
        except (ValueError,ZeroDivisionError):
            continue
    for m in _VALUE.finditer(t):
        i,j = m.span()
        if any(i < b and j > a for a,b in occupied):
            continue
        try:
            n,unit = _parse(m[0])
        except (ValueError,ZeroDivisionError):
            continue
        if _date_or_ordinal(t,i,j,unit,n) or t[j:].startswith(("左右","上下","余","多","许")):
            continue
        before,after = t[:i],t[j:]
        if re.match(rf"[（(]含{re.escape(m[0])}[）)]",after):
            j += len(m[0])+3
            after = t[j:]
        prefix = _PREFIX.search(before)
        if not prefix and not unit:
            prefix = _RATIO.search(before)
        atleast = _AT_LEAST.search(before)
        suffix = _SUFFIX.match(after)
        op = None
        if prefix:
            if _NOT_DIRECT.search(t[:prefix.start()]) or (prefix["op"]=="满" and t[:prefix.start()].endswith(("期","届"))):
                continue
            op = _OP[prefix["op"]]
            i = prefix.start()
        elif atleast:
            op = "ge"
            i = atleast.start()
        elif before.endswith("不得超出舷外各") and unit in ("米","厘米","毫米"):
            op = "le"
            i -= len("不得超出舷外各")
        elif m[0]=="过半数":
            if re.search(r"(?:不|未|没有)$",before):
                continue
            op = "gt"
        if suffix:
            endop = "ge" if suffix[0].endswith("以上") else "le"
            if op and op != endop:
                continue
            if suffix[0] in ("内","之内","范围内") and unit not in _TIME | {"米","厘米","毫米","公里","千米"}:
                continue
            j += len(suffix[0])
            op = endop
        if not op:
            if _EQUAL_BEFORE.search(before) or _FIXED_AFTER.match(after):
                op = "eq"
            elif before.endswith("按照") and after.startswith(("配置","提供")):
                op = "eq"
        if op:
            out.append((i,_record(span(i,j),op,n,unit)))
    return [record for _,record in sorted(out,key=lambda pair:pair[0])]
