from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
catalog=json.loads((root/'translations.json').read_text(encoding='utf-8'))
lines=['// Generated from translations.json; keep longest keys first.','struct TranslationRow { string en,fa,ar,zh,fr,hi,es; };','TranslationRow translations[]={']
for key in sorted(catalog,key=len,reverse=True):
 row=catalog[key];lines.append(' {'+','.join(json.dumps(row.get(k,key),ensure_ascii=False) for k in ['en','fa','ar','zh','fr','hi','es'])+'},')
lines[-1]=lines[-1].rstrip(',');lines+=['};']
(root/'Source/Alireza/TranslationCatalog.mqh').write_text('\n'.join(lines)+'\n',encoding='utf-8')
