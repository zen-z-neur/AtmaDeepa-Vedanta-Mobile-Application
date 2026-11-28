Set fso = CreateObject("Scripting.FileSystemObject")
rootDir = fso.GetParentFolderName(fso.GetParentFolderName(fso.GetParentFolderName(WScript.ScriptFullName)))
batPath = rootDir & "\Start_Scripture_Studio.bat"
CreateObject("WScript.Shell").Run Chr(34) & batPath & Chr(34), 0, False
