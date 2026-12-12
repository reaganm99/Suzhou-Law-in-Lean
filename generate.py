"""Build the article-level draft from the checked-in snapshot. No network or packages."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import sys
import bounds

ROOT = Path(__file__).resolve().parent
D = ROOT / "Suzhou"
def q(s): return json.dumps(s, ensure_ascii=False)
def arr(items): return '[' + ', '.join(items) + ']'
def bound(b):
    phrase, op, n, d, unit = b
    assert d > 0 and n >= 0
    return f'⟨{q(phrase)}, .{op}, {n}, {d}, {q(unit)}⟩'
def fact(s): return '.fact ' + q(s)
def node(op, a, b): return f'.{op} ({a}) ({b})'
def combine(op, xs):
    x = xs[0]
    for y in xs[1:]:
        x = node(op, x, y)
    return x
def atom(s):
    """Split simple ranges only if they have one identifiable quantity."""
    bs = bounds.extract(s)
    if bs and len(bs) <= 2 and s.endswith(bs[-1][0]):
        key = s.split(bs[0][0])[0].removesuffix('为')
        if key and len(key) < 24 and not re.search('，|、|或者|第|违反|未按|以下|以上', key):
            if s[len(key):].removeprefix("为") == ''.join(dict.fromkeys(b[0] for b in bs)):
                return combine('both',[f'.threshold {q(key)} {bound(b)}' for b in bs])
    return fact(s)
def condition(s):
    s = s.strip('，')
    if not s: return '.always'
    if s.endswith('的') and len(s)>2: s=s[:-1]
    if '或者' in s and '，' not in s and len(s.split('或者'))<=4 and all(len(y)>=4 for y in s.split('或者')):
        return combine('either', [atom(y) for y in s.split('或者')])
    return atom(s)
def exclusion(x):
    if not x: return '.never'
    return combine('either',[condition(y) for y in x])

# A modal cue is removed only where the remaining two parts can be retained.
MODES = {
    '不得':'ban','禁止':'ban','严禁':'ban','不准':'ban','不应当':'ban','不能擅自':'ban',
    '应当':'duty','必须':'duty','须经':'duty','有义务':'duty',
    '可以':'permission','有权':'right','享有':'right','有权利':'right',
    '负责':'responsibility','主管':'responsibility','承担':'responsibility',
    '鼓励':'promote','倡导':'promote','支持':'promote','提倡':'promote',
    '坚持':'principle','遵循':'principle','实行':'procedure','建立':'procedure',
    '设立':'procedure','组织实施':'procedure','制定':'procedure','组织开展':'procedure',
    '有权决定':'power','有权要求':'power','决定是否':'power','有权查阅':'power',
}
PRIMARY = re.compile(r'不应当|不得|严禁|禁止(?!开山采石工作|猎捕陆生野生动物的监督|燃放烟花爆竹的区域)|不准|必须|应当|须经|有义务|可以|有权决定|有权要求|有权查阅|有权利|(?<!所)(?<!享)有权(?!人)|享有|不能擅自')
SECOND = re.compile(r'负责(?!人)|主管(?!部门|机关|人员|单位|机构|领导)|承担|鼓励|倡导|支持|提倡|坚持|遵循|实行|建立|设立|组织实施|组织开展|制定(?!本条例)|决定是否')
PUNISH = re.compile(r'责令|处以|罚款|没收|依法追究|追究.*责任|给予.*(?:处罚|处分)|予以处罚|吊销|处(?:一|二|三|四|五|六|七|八|九|十|警告|[0-9])')
ITEM = re.compile('^[（(][一二三四五六七八九十百]+[）)]')
PUNCT = '，；。：:、'
def clean(s):return s.strip(PUNCT+' \n')
def rule(mode,actor,action,tests=(),unless=(),limits=None):
    assert action and mode
    bds=bounds.extract(action) if limits is None else limits
    g=combine('both',tests) if tests else '.always'
    return (mode,actor,g,exclusion(unless),action,bds)
def display(r):
    m,a,g,e,v,b=r
    return '⟨.'+m+', '+q(a)+', '+g+', '+e+', '+q(v)+', '+arr(map(bound,b))+'⟩'
def pieces(s):
    # Split independent modal clauses. Keep the shared subject of a second clause.
    groups = re.split(r'，(?=(?:并且|并|但|同时|但是)?(?:不得|严禁|禁止|必须|应当|有权|可以|鼓励|倡导))',s)
    if len(groups)>1 and not PRIMARY.search(groups[0]) and not SECOND.search(groups[0]):
        groups[:2]=['，'.join(groups[:2])]
    return groups
def parse_clause(s, shared='', default='', base=(), exc=(), is_item=False):
    s=clean(s)
    tests=list(base)
    if not s: return []
    # Declarative, definitional and commencement clauses have different semantics.
    if s.startswith(('为了','为加强','为保护','为促进','为规范','为保障')) and '制定本' in s:
        return [rule('purpose','',s,tests,exc)]
    if re.match(r'^本(?:条例|规定|办法|决定)自.*施行',s):
        return [rule('commence',s.split('自',1)[0],s.split('自',1)[1],tests,exc)]
    if '同时废止' in s: return [rule('repeal','',s,tests,exc)]
    d=re.match(r'^(?:本(?:条例|规定|办法|决定)所称)?([^，]{1,42}?)，?(?:是指|指的是)(.+)',s)
    if d: return [rule('definition',d[1],d[2],tests,exc)]
    if re.search('适用本(?:条例|规定|办法|决定)|本(?:条例|规定|办法|决定)(?:不)?适用于',s):
        return [rule('scope','',s,tests,exc)]
    if re.search('从其规定|依照其规定|适用其规定|按照其规定|另有规定的，|已有处罚规定的',s):
        m=re.match('(.+?的)，(.+)',s)
        if m: return [rule('referral','',m[2],tests+[condition(m[1])],exc)]
        return [rule('referral','',s,tests,exc)]
    # Extract antecedents without asserting that unspecified evidence is false.
    m=re.match(r'^(.{1,130}?的)，(.+)',s)
    if m and not PRIMARY.search(m[1]) and not PUNISH.search(m[1].replace('处罚规定','')):
        tests.extend(condition(c) for c in m[1].split('，') if c)
        s=m[2]
    elif '，' in s:
        p,t=s.split('，',1)
        if t and not PRIMARY.search(p) and (p.startswith(('未经','非经','除非','违反本','对于','在本市','按照本条例第','根据本条例第','经批准','因特殊','发现','如果')) or p.endswith(('之前','以后','届满','期间','之内','日内','之前','时','内','情形下','之后','前','后'))):
            tests.append(condition(p))
            s=t
    if not s:return []
    if PUNISH.search(s) and not s.startswith(('不得','禁止','严禁')) and not ('不得' in s and '罚款' not in s):
        who=shared
        m=re.match(r'^由(.{1,68}?)(?=(?:批评教育|依法|按规定|按照|对|责令|给予|处以|处[一二三四五六七八九十]|没收|追究|予以|进行|吊销))(.+)',s)
        if m:who,s=m[1],m[2]
        if re.search('[、，]对个人',s) and '对单位' in s:
            x,y = re.split('[、，]对个人',s,1)
            return [rule('sanction',who,x,tests+[fact('当事人为单位')],exc),
                    rule('sanction',who,'对个人'+y,tests+[fact('当事人为个人')],exc)]
        return [rule('sanction',who,s,tests,exc)]
    if s.endswith(('按照有关规定执行','按照国家有关规定执行','按照法律、法规和有关规定执行','依照有关规定执行')):
        return [rule('referral',shared,s,tests,exc)]
    result=[]
    for part in pieces(s):
        if not part: continue
        part=re.sub(r'^(?:并且|同时|但是|并|但)(?=不得|应当|可以|禁止|有权|必须|严禁|鼓励|倡导)','',part)
        step=tests[:]
        if part.startswith(('不得超过','不得少于','不得低于','不得高于','不得小于','不得多于')):
            result.append(rule('duty',shared,part,step,exc))
            continue
        if '不承担' in part:
            x,y=part.split('不承担',1)
            shared=x or shared
            result.append(rule('exemption',shared,'承担'+y,step,exc))
            continue
        cue=PRIMARY.search(part)
        if not cue or (cue.start()>0 and part.startswith(('鼓励','支持','倡导','提倡'))):
            cue=SECOND.search(part)
        if cue and not part[cue.end():]:
            cue=None
        if cue:
            left,verb,right=clean(part[:cue.start()]),cue[0],clean(part[cue.end():])
            if not right:result.append(rule('statement',shared,part,step,exc));continue
            mode=MODES[verb]
            if left and '，' in left:
                pre,last=left.rsplit('，',1)
                if len(last)<25 and last.endswith(('部门','机构','人员','组织','机关','政府','人','单位','企业','者','学校','机构','委员会','当事人','主体','协会','公司')):
                    step.append(condition(pre));left=last
                elif last.startswith(('按照','根据','对','在','依照','依其','经')):
                    step.append(condition(last)); left=pre
            if left.startswith(('未经','非经','经批准','违反本条例')) or left.endswith(('时','后','前','范围内')):
                step.append(condition(left));left=''
            if left: shared=left
            if verb in ('不得','禁止','严禁','不准','不应当','应当','必须','有义务','可以','有权','享有','有权利','负责','是指'):
                content=right
            else: content=verb+right
            if verb=='不得' and right.startswith(('超过','低于','少于','大于','高于','多于','小于','超出')):
                mode='duty';content='不得'+right
            if verb=='负责' and right.startswith(('人，','人应','人或')):mode='statement';content=part
            result.append(rule(mode,shared,content,step,exc))
        else:
            mode=default or 'statement'
            if '下列' in part and not default:mode='procedure'
            if re.match('^(促进|推动|推进|完善|探索|加快|优化|健全|推广|加强|深化|培育|加大|引导|倡导|开展|鼓励)',part):
                mode='promote' if not default else default
            if re.search('依法负有|的责任$|的职责$',part):mode='responsibility'
            if re.search('依法予以|依法给予|给予表彰|给予奖励|给予批评|依法处理|予以撤销|予以注销|予以制止|纳入公共信用',part):mode='procedure'
            if '原则' in part:mode='principle'
            if part.startswith(('任何单位和个人不得','严禁')):mode='ban'
            if part.startswith(('对违反','依照','按照')) and part.endswith(('执行','办理','处理')):mode='referral'
            result.append(rule(mode,shared,part,step,exc))
    return result

def sentence(s,shared='',default='',base=(),is_item=False):
    s=clean(s)
    if not s: return []
    raw=s
    if '；但是，' in s and s.endswith('除外'):s=s.replace('；但是，','，但是')
    if '），但应当' in s and '除外）' in s:
        first,second=s.split('，但应当',1)
        rr=sentence(first,shared,default,base,is_item)
        return rr+sentence('应当'+second,rr[-1][1],default,base,is_item)
    exc=[]
    m=re.match(r'^除(.+?)外，(.+)',s)
    if m:
        exc.extend(m[1].split('、'));s=m[2]
    m=re.match(r'^(.+?)，(?:但(?:是)?)?([^，]+?)除外$',s)
    if m: s=m[1];exc.append(m[2])
    m=re.search(r'（([^（）]+?)除外）',s)
    if m:
        exc.append(m[1]);s=s[:m.start()]+s[m.end():]
    out=[]
    group=list(base)
    for i,term in enumerate(s.split('；')):
        if not term: continue
        if i and term.startswith(('但','但是')) and term.endswith('除外'):
            if out:
                why=condition(term.removeprefix('但是').removeprefix('但').strip('，')[:-2])
                r=out[-1];out[-1]=(*r[:3],node('either',r[3],why),*r[4:])
            continue
        if i and out and re.match('^(逾期|拒不|情节|造成|构成|其中|对个人|对单位|没有违法所得|再次|经责令)',term):
            group=[out[0][2]] if out[0][2]!='.always' else list(base)
            if out[0][0]=='sanction':shared='' if term.startswith('构成犯罪') else out[0][1]
        out.extend(parse_clause(term,shared,default,group,exc,is_item))
    return out or [rule('statement',shared,raw,base)]

def draft(text):
    # Preserve enumerations and bind a list of alternative antecedents to the consequence in the heading.
    lines=re.split(r'\n|(?<=[：:；。])(?=（[一二三四五六七八九十]+）)',text)
    result=[]; header=''; parent=None
    for line in lines:
        if not line:continue
        listed=ITEM.match(line)
        if not listed:header='';parent=None
        else:line=line[listed.end():]
        for j,s in enumerate(line.split('。')):
            if not clean(s):continue
            if not listed and s.endswith(('：',':')):
                header=clean(s)
                alternative='下列情形之一' in header or '下列行为之一' in header
                hs=sentence(header)
                parent=hs[-1]
                if not alternative:result.extend(hs)
                continue
            if listed and parent and not j:
                if '下列情形之一' in header or '下列行为之一' in header:
                    if PUNISH.search(s) and ('处罚' in header or '处理' in header):
                        who=re.search('由([^，]+?)(?:按照|予以|给予|依法|进行|处罚)',header)
                        result.extend(sentence(s,who[1] if who else '', 'sanction',
                            [fact('尚不构成犯罪')] if '尚不构成犯罪' in header else []))
                    else:
                        consequent=re.sub(r'(^|，)有下列(?:行为|情形)之一的?，',r'\1',header)
                        consequent=consequent.replace('下列情形之一','所列情形').replace('下列行为之一','所列行为')
                        result.extend(sentence(consequent,base=[condition(clean(s))]))
                else:
                    kind=parent[0]
                    if '禁止' in header or '不得有下列' in header:kind='ban'
                    if '所称' in header or '下列用语' in header:kind='definition'
                    if '职责' in header:kind='responsibility'
                    if '应当' in header and kind=='procedure':kind='duty'
                    base=[parent[2]] if parent[2]!='.always' else []
                    result.extend(sentence(s,parent[1],kind,base,True))
            elif s.startswith(('但是','但')) and s.endswith('除外') and result:
                why=condition(s.removeprefix('但是').removeprefix('但').strip('，')[:-2])
                r=result[-1];result[-1]=(*r[:3],node('either',r[3],why),*r[4:])
            else:result.extend(sentence(s))
    return result or [rule('statement','',text)]

# Corrections for recurrent scope and branching problems in the automatic pass.
def refine(title, n, text):
    def choice(*xs):return combine('either',[fact(x) for x in xs])
    if title=='苏州市节约用水条例':
        if n==30:
            g=[fact('新建项目'),atom('规划用地面积二万平方米以上')]
            return [rule('duty','新建项目',v,g) for v in
                    ('配套建设雨水净化设施','配套建设雨水渗透设施','配套建设雨水收集利用设施')]
        if n==31:
            uses=choice('城市绿化','生态景观','环境卫生','车辆冲洗','建筑施工','其他同类用水')
            return [rule('duty','本市各级人民政府',v+'取用再生水、雨水或者河水的相关配套设施') for v in ('规划','建设')]+[
                rule('principle','用水者','优先选择使用符合标准的再生水、雨水或者河水',[uses]),
                rule('duty','用水者','减少公共供水使用量',[uses]),
                rule('ban','用水者','取用公共供水',[choice('公共绿化浇灌','道路冲洗')],['喷雾降温','降尘'])]
    if title=='苏州市人工智能产业发展和应用促进条例':
        if n==57:
            return [rule('duty','处理人工智能数据的相关主体',a) for a in text.split('。')[0].split('，')]+[
                rule('duty','个人信息处理者','符合法律、法规和有关规定',[fact('处理个人信息')]),
                rule('ban','个人信息处理者','利用人工智能技术违法采集、使用个人信息',[fact('处理个人信息')])]
        if n==58:
            return [rule('duty','算法提供者','以适当方式公示算法推荐服务的基本原理、目的意图和主要运行机制等',
                         [choice('算法用于公共决策领域','算法用于涉及公共利益的商业领域')])]
    if title=='苏州市禁止开山采石条例':
        if n==4:return [rule('duty','保护责任主体','严加保护本市行政区域内的山体'),
            rule('ban','任何主体','非法开山采石'),
            rule('ban','建设主体','新建开山采石企业和宕口',unless=['经省人民政府同意'])]
        if n in (9,10):
            agency='自然资源和规划主管部门'
            def fines(g,order,pct,fixed):
                return [rule('sanction',agency,order+'，没收违法所得',[g]),
                    rule('sanction',agency,'并处以违法所得百分之'+pct+'以下罚款',[g,fact('违法所得可计算')]),
                    rule('sanction',agency,'处以'+fixed+'罚款',[g,fact('违法所得无法计算')])]
            if n==9:
                a=fact('非法开山采石');b=fact('超越规定的范围开山采石')
                out=fines(a,'责令立即停止开采','五十','五万元以上十万元以下')
            else:
                a=node('both',fact('违反第七条第一项'),fact('开山采石企业或者宕口未在规定的期限内关闭'))
                b=node('both',fact('违反第七条第二项、第三项规定'),choice('开山采石企业进行破坏性开采','未进行清理性开采'))
                out=[rule('sanction','市、县级市（区）人民政府','责令关闭，没收违法所得，并处以三万元以上五万元以下罚款',[a])]
            return out+[rule('sanction','','依法追究刑事责任',[a,fact('构成犯罪')])]+fines(b,'责令改正','三十','一万元以上三万元以下')+[
                rule('sanction',agency,'依法吊销采矿许可证',[b,fact('拒不改正')])]
    if title=='苏州市出租房屋居住安全管理条例' and n==11:
        living=fact('起居室（厅）')
        allow=[living,atom('使用面积十二平方米以上')]
        return [rule('duty','出租人','以一间设有外墙窗户的卧室、起居室（厅）为最小出租单位'),
            rule('ban','出租人','隔断出租',[node('either',fact('卧室'),node('both',living,'.threshold "使用面积" ⟨"不满十二平方米", .lt, 12, 1, "平方米"⟩'))]),
            rule('permission','出租人','隔断出一间居室出租',allow,['县级市（区）人民政府规定起居室（厅）不得隔断出租']),
            rule('duty','出租人','采用轻质不燃材料固定围护',[fact('起居室（厅）允许隔断出租')]),
            rule('duty','出租人','具备直接天然采光和自然通风条件，保障房屋整体结构安全',[fact('已隔断出租')]),
            rule('ban','出租人','影响人员疏散、逃生和消防救援',[fact('已隔断出租')]),
            rule('ban','出租人','出租用于居住',[choice('厨房','卫生间','阳台','车库','地下储藏室')])]
    if title=='苏州市生活垃圾分类管理条例' and n==51:
        actor='环境卫生主管部门'
        first=[fact('违反第二十一条第一款规定'),fact('未在指定的地点分类投放生活垃圾')]
        other=[fact('违反第二十一条第五款规定'),choice('将建筑装修垃圾投放至生活垃圾收集容器内','将绿化作业垃圾投放至生活垃圾收集容器内')]
        return [rule('sanction',actor,'批评教育、责令改正',first)]+[
            rule('sanction',actor,'对'+who+'处以'+amount+'罚款',gs+[fact('当事人为'+who)])
            for gs,who,amount in [(first+[fact('情节严重')],'单位','五万元以上五十万元以下'),
                (first+[fact('情节严重')],'个人','五十元以上二百元以下'),
                (other,'单位','五百元以上五千元以下'),(other,'个人','二百元以上一千元以下')]]
    if title=='苏州市制定地方性法规条例':
        if n in (33,48):
            plenum=n==33
            electorate='全体代表' if plenum else '常务委员会全体组成人员'
            meeting='大会全体会议' if plenum else '常务委员会全体会议'
            return [rule('procedure','法制委员会','根据审议意见修改并提出地方性法规草案表决稿',
                          [fact('地方性法规草案修改稿经'+('各代表团' if plenum else '常务委员会会议')+'审议')]),
                    rule('procedure','主席团' if plenum else '','提请'+meeting+'表决',
                         [fact('已提出表决稿')]+([] if plenum else [fact('经主任会议同意')])),
                    rule('procedure',meeting,'表决稿达到通过票数要求',[fact('已交付全体会议表决'),
                         '.threshold '+q('赞成票占'+electorate+'比例')+' ⟨"过半数", .gt, 1, 2, ""⟩'])]
        if n==56:return [rule('power','常务委员会','解释地方性法规',[choice('规定需要进一步明确具体含义','施行后出现新情况，需要明确适用依据')]),
                         rule('responsibility','实施地方性法规的主管机关','在各自的职责范围内解释',[fact('属于地方性法规具体应用的问题')])]
    if title=='苏州市人民代表大会代表议案工作条例' and n==16:
        withdrawal=node('either',fact('领衔代表书面要求撤回'),node('both',fact('部分附议代表要求撤回'),'.threshold "撤回后联名代表人数" ⟨"不足十人", .lt, 10, 1, "人"⟩'))
        return [rule('procedure','会议','即行终止审议',[fact('列入大会会议议程'),fact('尚未交付全体会议表决或者决定'),withdrawal,fact('经主席团同意')]),
                rule('procedure','','即行终止处理',[fact('未列入大会会议议程'),withdrawal])]
    if title=='苏州市住宅区物业管理条例':
        if n==26:return [rule('procedure','业主委员会成员','资格自行终止',
                      [choice(*(clean(ITEM.sub('',s)).removesuffix('的') for s in text.splitlines()[1:]))])]
        if n==85:return [rule('duty','公告或公示义务主体','期限不少于七日',[fact('本条例对公告和公示的期限未作具体规定')])]
    if title=='苏州市地名管理条例' and n==15:
        return [rule('definition','标准地名','经批准的合规地名',[fact('符合地名管理规定'),fact('经批准')]),
                rule('definition','标准地名','视为标准地名',[fact('施行前经地名主管部门普查认定'),fact('仍在使用')])]
    if title=='苏州市城市更新条例' and n==36:
        return [rule('exemption','城市更新项目','增收土地价款',[fact('涉及低效工业用地'),fact('符合国土空间详细规划'),
            fact('不改变土地用途'),fact('增加容积率和增建结建式地下空间')])]
    if title=='苏州市阳澄湖水源水质保护条例' and n==11:
        return [rule('scope','二级保护区','纳入二级保护区',[choice('阳澄湖','傀儡湖','沿岸纵深一千米的水域和陆域')],['已划为一级保护区'])]
    if title=='苏州市献血条例' and n==30:
        family='配偶、父母、子女、兄弟姐妹及配偶的父母'
        return [rule('right','献血者','按其献血量的三倍计量免费用血',[fact('医疗临床用血')],limits=[('三倍','eq',3,1,'倍')]),
            rule('right','献血者的'+family,'累计免费用血按献血者献血量等量提供',[fact('需要医疗临床用血')]),
            rule('right','献血者','本人终身免费用血',[atom('累计献血量八百毫升以上')]),
            rule('right','志愿者','本人终身免费用血',[fact('捐献造血干细胞')]),
            rule('right','捐献造血干细胞志愿者的'+family,'免费用血量累计按八百毫升提供',[fact('需要医疗临床用血')],limits=[('八百毫升','eq',800,1,'毫升')]),
            rule('referral','成分血献血者及其上述亲属','免费用血折算标准按照国家、省有关规定执行')]
    rs=draft(text)
    # Article-specific readings for provisions written without an explicit modal verb.
    readings={
        'definition':'园林保护12 优化营商9 大运河文化16 市政设施25 市民体育7 精神卫生12 终身学习6 阳澄湖9',
        'scope':'关于执法检查4 轨道交通19 轨道交通20 阳澄湖10 阳澄湖12',
        'sanction':'园林保护22 古建筑保护19 城乡规划43 湿地保护37 献血35 轨道交通54',
        'promote':'国家历史40 城市绿化7 客运出租6 科技创新10',
        'right':'慈善促进25',
        'referral':'古城墙24 城市市容36 大运河文化17 市政设施55 智能车联网43',
        'exemption':'科技创新66',
        'duty':'城市市容12',
        'procedure':'代表议案工作20 决定重大事项8 制定地方性33 制定地方性48 制定地方性59 古城墙10 古城墙14 城乡规划22 城乡规划24 城乡规划33 城市市容52 生态补偿13 道路交通安全25',
        'responsibility':'中小学生人身伤害3 住宅区物业31 公路18 制定地方性11 古树名木18 太湖生态岛5 妇女权益2 客运出租35 教育督导7 档案9 残疾人5 河道管理14 湿地保护12 生活垃圾8 轨道交通6 阳澄湖6'
    }
    if all(r[0]=='statement' for r in rs):
        for mode,refs in readings.items():
            if any(re.sub('[0-9]+$','',k) in title and int(re.search('[0-9]+$',k)[0])==n for k in refs.split()):
                return [(mode,*r[1:]) for r in rs]
    return rs


def numeral(i):
    ds='零一二三四五六七八九'
    if i<10:return ds[i]
    return (ds[i//10] if i>=20 else '')+'十'+(ds[i%10] if i%10 else '')

def render(l,stats):
    title=l['title']
    ns='Suzhou.«'+title+'»'
    articles=l['articles']
    digest=hashlib.sha256('\n'.join(a['text'] for a in articles).encode()).hexdigest()
    assert l['sha256']==digest and len(articles)>0, title
    lines=['import Suzhou.Core','','/-!', '# '+title,'',l['authority']+' · '+l['category'],
        l['history'],'',l['url']]
    if l['checked_with']: lines.append(l['checked_with'])
    if l['status']!=3:lines+=['','注意　索引状态异常。效力待核，不计入主目录合计。']
    lines+=['','逐条结构化初译。开放概念、条件作用域和主体归属须对照原文复核。','-/','',f'namespace {ns}','']
    defs=[];chapter=''
    if l['preface']:lines+=['-- '+l['preface'],'def preface : Rule := '+display(rule('purpose','',l['preface'])),'']
    for n,a in enumerate(articles,1):
        assert n==a['no'] and a['text'].endswith('。')
        if chapter!=a['chapter']:
            chapter=a['chapter']
            lines.extend(['/- '+chapter+' -/',''])
        label=numeral(n)+'、' if title.endswith('决定') else '第'+numeral(n)+'条　'
        lines+=['-- '+t for t in (label+a['text']).splitlines()]
        rules=refine(title,n,a['text'])
        assert rules and all(r[4] for r in rules)
        stats.update(r[0] for r in rules)
        stats['tests']+=sum(r[2]!='.always' for r in rules)
        stats['exceptions']+=sum(r[3]!='.never' for r in rules)
        stats['limits']+=sum(len(r[-1])+r[2].count('.threshold')+r[3].count('.threshold') for r in rules)
        stats['only_open']+=int(all(r[0]=='statement' for r in rules))
        defs.append(f'art{n}')
        lines+=[f'def art{n} : Article := ⟨{n}, [',
                '  '+',\n  '.join(display(r) for r in rules)+']⟩','']
    lines+=['def law : Regulation := ⟨'+q(title)+', [']
    lines.append('  '+',\n  '.join(', '.join(defs[i:i+10]) for i in range(0,len(defs),10))+']⟩')
    lines+=['',f'end {ns}','']
    return '\n'.join(lines)

def run(check):
    corpus=json.loads((ROOT/'corpus.json').read_text(encoding='utf8'))
    assert len(set(l['title'] for l in corpus))==len(set(l['id'] for l in corpus))==len(corpus)==74
    assert sum(len(l['articles']) for l in corpus)==2979
    stats=Counter()
    modules=['Suzhou.«'+l['title']+'»' for l in corpus]
    files={D/(l['title']+'.lean'):render(l,stats) for l in corpus}
    root=['import '+m for m in modules]+['import Suzhou.'+m for m in ['Water','Quarry','AI','Checks']]
    for status,key in [(3,'catalog'),(-1,'pending')]:
        refs=[m+'.law' for m,l in zip(modules,corpus) if l['status']==status]
        root+=['','def Suzhou.'+key+' : List Suzhou.Regulation := [','  '+',\n  '.join(refs)+']']
    files[ROOT/'Suzhou.lean']='\n'.join(root)+'\n'
    for p,text in files.items():
        if check:
            if not p.is_file() or p.read_bytes()!=text.encode():raise SystemExit('Rebuild needed: '+p.name)
        else:p.write_bytes(text.encode())
    assert set(D.glob('苏州*.lean'))==set(files)-{ROOT/'Suzhou.lean'}
    print('74 texts, 2979 numbered units,',sum(t.count('⟨.') for t in files.values()),'rules including preface')
    print(dict(stats))

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--check', action='store_true')
    run(p.parse_args().check)
