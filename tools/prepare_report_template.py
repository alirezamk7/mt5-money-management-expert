from pathlib import Path
import json
source=Path(__file__).resolve().parents[1]/'Source'/'Alireza'
html=(source/'ReportTemplate.html').read_text(encoding='utf-8')
lines=['#ifndef ALIREZA_REPORT_TEMPLATE','#define ALIREZA_REPORT_TEMPLATE','const string REPORT_TEMPLATE =']
lines.extend(json.dumps(line,ensure_ascii=False) for line in html.splitlines(keepends=True));lines[-1]+=';';lines.append('#endif')
(source/'ReportTemplate.mqh').write_text('\n'.join(lines)+'\n',encoding='utf-8')
