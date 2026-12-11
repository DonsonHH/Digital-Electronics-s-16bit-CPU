"""Preserve retained user slides via native PowerPoint InsertFromFile.

New slides were authored with Artifact Tool. This step combines those slides
with the unchanged course ISA/datapath/control slides, and aligns all notes.
"""
from pathlib import Path
import json,subprocess,sys
ROOT=Path(__file__).resolve().parents[1]
P=ROOT.parent

def assemble(build):
    story=json.loads((ROOT/'data/storyboard.json').read_text(encoding='utf-8'))
    index=json.loads((build/'authored_index.json').read_text())
    notes=build/'notes';notes.mkdir(exist_ok=True)
    original=P/'Pre6_Group2.pptx'
    if not original.exists():original=ROOT/'assets/source_inputs/Pre6_Group2.pptx'
    new=build/'output/new_slides.pptx'
    final=build/'merged_draft.pptx'
    playlist=[]
    for row in story:
        file,number=(original,row['existing']) if row['existing'] else (new,index[row['authored']])
        playlist.append((str(file.resolve()),number))
        text=f"Speaker {row['speaker']}; {row['seconds']} seconds. Section {row['code']}.\n{row['speech']}\n\nChinese cue: {row['cue']}\n\n"
        text+='Evidence: 板上可视化验证/data/material_evidence.json; records contain source paths and SHA256.\n'
        text+='CPU v1.6 AC1; ISA v1.5; unchanged core and memory RTL.\n'
        if row['authored'] in ('checksum','display','reset','timing','board'):
            text+='Current checksum demo: ees_checksum_demo_yil13ou_; board captures: ees_checksum_hardware_jzqvyr0l and ees_checksum_hardware_9bk_5ga8. Physical display observations are operator-confirmed, not board photographs.\n'
        if row['page'] in (9,10,12):text+='The illustrated cycle-level behavior is XSim simulation evidence, not a VIO waveform.\n'
        (notes/f"{row['page']:02}.txt").write_text(text,encoding='utf-8')
    backups=[('coverage','A1'),('checks','A2')]
    for key,_ in backups:playlist.append((str(new.resolve()),index[key]))
    playlist.append((str(original.resolve()),25))
    for name in ('all_ops','baseline','loop','memory_copy','copy_checksum'):
        playlist.append((str(new.resolve()),index['wave_'+name]))
    for i in range(20,28):
        (notes/f'{i:02}.txt').write_text('BACKUP ONLY. Not included in the 13:50 main script.\n'+
            ('WB-to-MEM is an archived offline candidate, not enabled in the default AC1 demo.' if i==22 else 'Source and coverage: 板上可视化验证/data/material_evidence.json.\nXSim screenshots are simulation evidence; their Value column follows the cursor.'),encoding='utf-8')
    (build/'playlist.tsv').write_text(''.join(f'{a}\t{b}\n' for a,b in playlist),encoding='utf-8')
    def q(s):return '"'+str(s).replace('"','""')+'"'
    script='''Option Explicit
Dim app,pres,ownsApp,initialCount,lines,line,pair,slide,shape,idx,footerFound,bodyFound,txt,notePath
Dim fso,reader,content,footerShape,scopeShape
On Error Resume Next
ownsApp=False
Set app=GetObject(,"PowerPoint.Application")
If Err.Number<>0 Then
 Err.Clear
 Set app=CreateObject("PowerPoint.Application")
 ownsApp=True
End If
CheckError "connect"
initialCount=app.Presentations.Count
Set pres=app.Presentations.Add(0)
pres.PageSetup.SlideWidth=960
pres.PageSetup.SlideHeight=540
Set fso=CreateObject("Scripting.FileSystemObject")
content=ReadUtf8(PLAYLIST)
lines=Split(Replace(content,vbCr,""),vbLf)
For Each line In lines
 If Len(line)>0 Then
  pair=Split(line,vbTab)
  idx=pres.Slides.InsertFromFile(pair(0),pres.Slides.Count,CInt(pair(1)),CInt(pair(1)))
  CheckError "insert slide"
 End If
Next
For Each slide In pres.Slides
 footerFound=False
 For Each shape In slide.Shapes
  If shape.HasTextFrame Then
   txt=shape.TextFrame.TextRange.Text
   If slide.SlideIndex=22 Then
    If Left(txt,3)="5.4" Then shape.TextFrame.TextRange.Text="A3 Offline WB-to-MEM candidate"
    If txt="5 Performance and Trade-offs" Then shape.TextFrame.TextRange.Text="BACKUP / EVIDENCE"
   End If
   If InStr(txt,"Group 2 Pre6")>0 Then
    If slide.SlideIndex<=19 Then
     shape.TextFrame.TextRange.Text="Group 2 Pre6   " & Right("0" & slide.SlideIndex,2) & " / 19"
    Else
     shape.TextFrame.TextRange.Text="Group 2 Pre6   Backup A" & (slide.SlideIndex-19)
    End If
    footerFound=True
   End If
  End If
 Next
 If Not footerFound Then
  Set footerShape=slide.Shapes.AddTextbox(1,39,514,450,17)
  footerShape.TextFrame.TextRange.Text="Group 2 Pre6   " & Right("0" & slide.SlideIndex,2) & " / 19"
  footerShape.TextFrame.TextRange.Font.Name="Arial"
  footerShape.TextFrame.TextRange.Font.Size=11
 End If
 If slide.SlideIndex=22 Then
  Set scopeShape=slide.Shapes.AddTextbox(1,39,411,882,45)
  scopeShape.TextFrame.TextRange.Text="Archived comparison harness; the +86 LUT / +2 FF excludes the new display and checker."
  scopeShape.TextFrame.TextRange.Font.Name="Arial"
  scopeShape.TextFrame.TextRange.Font.Size=17
 End If
 bodyFound=False
 For Each shape In slide.NotesPage.Shapes
  If shape.Type=14 Then
   If shape.PlaceholderFormat.Type=2 Then
    shape.TextFrame.TextRange.Text=ReadUtf8(NOTES & "\\" & Right("0" & slide.SlideIndex,2) & ".txt")
    bodyFound=True
   End If
  End If
 Next
 If Not bodyFound Then Err.Raise 1001,,"Notes placeholder missing"
 CheckError "notes"
Next
pres.SaveAs OUTPUT,24
CheckError "save merged deck"
pres.Close
If ownsApp And initialCount=0 Then app.Quit
WScript.Echo "NATIVE_ASSEMBLY_COMPLETE slides=27 main=19 backup=8"
WScript.Quit 0
Function ReadUtf8(p)
 Dim s
 Set s=CreateObject("ADODB.Stream")
 s.Type=2:s.Charset="utf-8":s.Open:s.LoadFromFile p
 ReadUtf8=s.ReadText:s.Close
End Function
Sub CheckError(stage)
 If Err.Number<>0 Then
  WScript.Echo "ASSEMBLY_FAILED " & stage & " " & Err.Number & " " & Err.Description
  On Error Resume Next
  If Not pres Is Nothing Then pres.Close
  If ownsApp And initialCount=0 Then app.Quit
  WScript.Quit 1
 End If
End Sub
'''.replace('PLAYLIST',q(build/'playlist.tsv')).replace('NOTES',q(notes)).replace('OUTPUT',q(final))
    script_path=build/'assemble.vbs';script_path.write_text(script,encoding='utf-16')
    subprocess.run([r'C:\Windows\System32\cscript.exe','//nologo',str(script_path)],check=True)
    return final

if __name__=='__main__':assemble(Path(sys.argv[1]).resolve())
