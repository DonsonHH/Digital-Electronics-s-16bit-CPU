Option Explicit
Dim app,doc,ownsApp,initialCount
On Error Resume Next
ownsApp=False
Set app=GetObject(,"Word.Application")
If Err.Number<>0 Then
 Err.Clear
 Set app=CreateObject("Word.Application")
 ownsApp=True
End If
CheckError "connect Word"
initialCount=app.Documents.Count
Set doc=app.Documents.Open(WScript.Arguments(0),False,True,False)
CheckError "open DOCX"
doc.Repaginate
doc.ExportAsFixedFormat WScript.Arguments(1),17,False
CheckError "native PDF export"
WScript.Echo "NATIVE_WORD_PAGES=" & doc.ComputeStatistics(2)
doc.Close 0
If ownsApp And initialCount=0 Then app.Quit
WScript.Quit 0
Sub CheckError(stage)
 If Err.Number<>0 Then
  WScript.Echo "WORD_FAILED " & stage & " " & Err.Number & " " & Err.Description
  On Error Resume Next
  If Not doc Is Nothing Then doc.Close 0
  If ownsApp And initialCount=0 Then app.Quit
  WScript.Quit 1
 End If
End Sub
