"""Repair two broken retained-series label references; values stay unchanged."""
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
from io import BytesIO
from lxml import etree as E
import json,sys,openpyxl
work=Path(sys.argv[1]);src=work/'merged_draft.pptx';dest=work/'merged_formula_fixed.pptx'
ns={'c':'http://schemas.openxmlformats.org/drawingml/2006/chart'}
with ZipFile(src) as z:
    wb=openpyxl.load_workbook(BytesIO(z.read('ppt/embeddings/Microsoft_Excel_Worksheet1.xlsx')),data_only=False)
    assert list(wb.active.values)==[('Category','AC1','Category','WB-to-MEM'),('memory_copy',15,'memory_copy',14),('copy_checksum',55,'copy_checksum',47)]
    root=E.fromstring(z.read('ppt/charts/chart2.xml'));changes=[]
    for ser,old,cell in zip(root.xpath('//c:ser',namespaces=ns),('AC1','WB-to-MEM'),('B1','D1')):
        f=ser.find('c:tx/c:strRef/c:f',ns);assert f.text==old
        f.text=f"'Chart Data'!${cell[0]}${cell[1:]}";changes.append(dict(before=old,after=f.text))
    with ZipFile(dest,'w',ZIP_DEFLATED) as out:
        for info in z.infolist():out.writestr(info,E.tostring(root,xml_declaration=True,encoding='UTF-8',standalone=True) if info.filename=='ppt/charts/chart2.xml' else z.read(info.filename))
(work/'chart_link_repair.json').write_text(json.dumps(changes,indent=2)+'\n',encoding='utf-8')
print('SERIES_LABEL_LINKS_REPAIRED: cached labels and numeric values unchanged')
