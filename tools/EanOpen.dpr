program EanOpen;
{ Headless note opener.
  Usage: EanOpen.exe <file> ["<phrase>"] [--out <path>]
         type note.ean | EanOpen.exe - ["<phrase>"] [--out <path>] }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  Ean.Envelope;

var
  Text, Phrase, Name, Line, OutFile: string;
  I: Integer;
  Plain: TBytes;
  Status: TEanOpenStatus;
  Detail: string;
begin
  if ParamCount < 1 then
  begin
    Writeln('usage: EanOpen.exe <file> ["<phrase>"] [--out <path>]');
    Writeln('       type note.ean | EanOpen.exe - ["<phrase>"] [--out <path>]');
    ExitCode := 2;
    Exit;
  end;

  Name := ParamStr(1);
  Phrase := '';
  OutFile := '';
  I := 2;
  while I <= ParamCount do
  begin
    if SameText(ParamStr(I), '--out') and (I < ParamCount) then
    begin
      OutFile := ParamStr(I + 1);
      Inc(I, 2);
    end
    else
    begin
      Phrase := ParamStr(I);
      Inc(I);
    end;
  end;

  if Name = '-' then
  begin
    Text := '';
    while not Eof(Input) do
    begin
      ReadLn(Input, Line);
      Text := Text + Line + sLineBreak;
    end;
  end
  else
  begin
    if not FileExists(Name) then
    begin
      Writeln('no such file: ', Name);
      ExitCode := 2;
      Exit;
    end;
    Text := TFile.ReadAllText(Name, TEncoding.ASCII);
  end;

  if EanOpenNote(Text, Phrase, Plain, Status, Detail) then
  begin
    if OutFile <> '' then
      TFile.WriteAllText(OutFile, TEncoding.UTF8.GetString(Plain), TEncoding.UTF8)
    else
      Write(TEncoding.UTF8.GetString(Plain));
    ExitCode := 0;
  end
  else
  begin
    Writeln(EanStatusText(Status));
    if Detail <> '' then
      Writeln('(', Detail, ')');
    ExitCode := 1;
  end;
end.
