/// <summary>
///   In-app help.  A topic list plus a read-only body — no external file, so
///   the program stays a single EXE.
/// </summary>
unit HelpForm;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls;

type
  TfrmHelp = class(TForm)
    lstTopics: TListBox;
    memBody: TMemo;
    btnClose: TButton;
    procedure FormCreate(Sender: TObject);
    procedure lstTopicsClick(Sender: TObject);
  private
    procedure ShowTopic(Index: Integer);
  end;

procedure ShowHelp(AOwner: TComponent);

implementation

{$R *.dfm}

type
  THelpTopic = record
    Title: string;
    Body: string;
  end;

function Topics: TArray<THelpTopic>;
begin
  SetLength(Result, 9);

  Result[0].Title := 'Getting started';
  Result[0].Body :=
    'Encrypt-A-Note turns a piece of text into a block of plain ASCII that you ' +
    'can paste into e-mail, a chat window, or anywhere else text survives.' + sLineBreak +
    sLineBreak +
    '1. Type or paste your text.' + sLineBreak +
    '2. Action | Encrypt (Ctrl+E).' + sLineBreak +
    '3. Pick a phrase, confirm it.' + sLineBreak +
    '4. Copy the result and send it.' + sLineBreak +
    sLineBreak +
    'The other side pastes it in, presses Action | Decrypt (Ctrl+D) and types ' +
    'the same phrase.  Nothing else is needed: no keys, no accounts, no server.' + sLineBreak +
    sLineBreak +
    'The phrase is never stored anywhere.  If it is lost, the note is lost.';

  Result[1].Title := 'Encrypting';
  Result[1].Body :=
    'Action | Encrypt replaces the editor contents with the encrypted note.' + sLineBreak +
    sLineBreak +
    'You will be asked for a phrase, then asked again to confirm it.  If the two ' +
    'do not match you start over — that is deliberate, a typo in a passphrase ' +
    'cannot be recovered later.' + sLineBreak +
    sLineBreak +
    'The whole editor is encrypted, not just the selection.  The note names the ' +
    'cipher and the key-derivation settings it used, so it can always be opened ' +
    'again even if the program defaults change later.';

  Result[2].Title := 'Decrypting';
  Result[2].Body :=
    'Paste the note, then Action | Decrypt (Ctrl+D).' + sLineBreak +
    sLineBreak +
    'If the note needs a phrase, you will be asked for it.  If it does not ' +
    '(a scrambled note), it opens immediately.' + sLineBreak +
    sLineBreak +
    'A wrong phrase gives "The phrase is wrong, or the note has been altered." ' +
    'rather than garbage: the encryption is authenticated, so a bad phrase and ' +
    'a tampered note are detected, not decoded.' + sLineBreak +
    sLineBreak +
    'Nothing is replaced until decryption succeeds.';

  Result[3].Title := 'Scramble without a phrase';
  Result[3].Body :=
    'Tick "Scramble without a phrase" when encrypting and the note is encrypted ' +
    'with a fixed public key instead of one derived from a passphrase.' + sLineBreak +
    sLineBreak +
    'Anyone who has this program can read such a note.  It hides the text from ' +
    'someone who intercepts it and does not have the program — a casual reader, ' +
    'a mail server, a screenshot.' + sLineBreak +
    sLineBreak +
    'It is not confidentiality.  Use it when two people cannot exchange a secret; ' +
    'use a phrase for anything that matters.  The status bar calls these notes ' +
    '"Scrambled Text" rather than "Encrypted Text" for exactly that reason.';

  Result[4].Title := 'Choosing a cipher';
  Result[4].Body :=
    'The drop-down after the Decrypt button picks the cipher used when ' +
    'encrypting.  It does not affect reading: every note says which cipher it ' +
    'used, and the program uses that.' + sLineBreak +
    sLineBreak +
    'AES-256-GCM (recommended)' + sLineBreak +
    '  One pass, authenticated, hardware accelerated.  The default for a reason.' + sLineBreak +
    sLineBreak +
    'AES-256-CBC + HMAC-SHA256' + sLineBreak +
    '  Encrypt-then-MAC with separate keys.  The classic construction, useful if ' +
    'a reader on the other side has CBC but not GCM.' + sLineBreak +
    sLineBreak +
    'ChaCha20-Poly1305' + sLineBreak +
    '  An authenticated stream cipher, offered only when Windows provides it.  ' +
    'Good on machines without AES acceleration.';

  Result[5].Title := 'Choosing a phrase';
  Result[5].Body :=
    'The phrase is the whole security of the note.' + sLineBreak +
    sLineBreak +
    'Every guess costs the attacker 600,000 PBKDF2 iterations — about ' +
    'three-quarters of a second per guess on this machine, or tens of thousands ' +
    'per second on a modern graphics card.' + sLineBreak +
    sLineBreak +
    'So: "password" is found in seconds.  A short sentence is found by anyone ' +
    'who knows your context.  Four or five random words, or 16+ random ' +
    'characters, are out of reach.' + sLineBreak +
    sLineBreak +
    'A good pattern is four unrelated words: "copper window tuesday anchor". ' +
    'Easy to type, hard to search.' + sLineBreak +
    sLineBreak +
    'There is no recovery, no hint, and no way to tell whether a phrase is ' +
    'strong until it matters.';

  Result[6].Title := 'Files and format';
  Result[6].Body :=
    'Action | Save File As writes the editor text to a file; the default ' +
    'extension is .ean, but any name works and the content is plain text.' + sLineBreak +
    sLineBreak +
    'A note looks like this:' + sLineBreak +
    sLineBreak +
    '  ********************** START  ENCRYPT-A-NOTE **********************' + sLineBreak +
    '  EAN/2/aes-256-gcm/pbkdf2-sha256/600000/256' + sLineBreak +
    '  salt=... nonce=...' + sLineBreak +
    '  <base64 ciphertext, 64 columns>' + sLineBreak +
    '  **********************  END   ENCRYPT-A-NOTE  **********************' + sLineBreak +
    sLineBreak +
    'The second line names the cipher, the key derivation and its cost. ' +
    'Notes written by older versions, which lacked the cipher field, still open.' + sLineBreak +
    sLineBreak +
    'Settings live in EncryptANote.ini next to the executable: font, colours, ' +
    'word wrap, chosen cipher, window size.  Delete the file to return to defaults.';

  Result[7].Title := 'Keyboard shortcuts';
  Result[7].Body :=
    'Ctrl+N   New' + sLineBreak +
    'Ctrl+O   Open file' + sLineBreak +
    'Ctrl+S   Save file as' + sLineBreak +
    'Ctrl+E   Encrypt' + sLineBreak +
    'Ctrl+D   Decrypt' + sLineBreak +
    'Ctrl+X   Cut' + sLineBreak +
    'Ctrl+C   Copy' + sLineBreak +
    'Ctrl+V   Paste' + sLineBreak +
    'Ctrl+Del Delete selection' + sLineBreak +
    'Ctrl+Z   Undo' + sLineBreak +
    'Ctrl+T   Text properties' + sLineBreak +
    'F1       This help';

  Result[8].Title := 'What it does not protect against';
  Result[8].Body :=
    'A note is only as safe as the machine it is read on and the phrase that ' +
    'protects it.' + sLineBreak +
    sLineBreak +
    'Not protected:' + sLineBreak +
    '  - a compromised computer: keyloggers, screen capture, the clipboard' + sLineBreak +
    '  - a weak passphrase, however strong the cipher' + sLineBreak +
    '  - metadata: the length of the plaintext is visible to anyone holding the note' + sLineBreak +
    '  - the scramble mode, which is obfuscation and not encryption' + sLineBreak +
    sLineBreak +
    'The cipher itself is Windows CNG: AES-256 or ChaCha20, both authenticated. ' +
    'AES-256 keeps roughly 128-bit strength against Grover''s algorithm.  No ' +
    'post-quantum key exchange is involved because there is no key exchange at all.';
end;

procedure ShowHelp(AOwner: TComponent);
var
  F: TfrmHelp;
begin
  F := TfrmHelp.Create(AOwner);
  try
    F.ShowModal;
  finally
    F.Free;
  end;
end;

procedure TfrmHelp.FormCreate(Sender: TObject);
var
  T: TArray<THelpTopic>;
  I: Integer;
begin
  T := Topics;
  lstTopics.Items.BeginUpdate;
  try
    lstTopics.Items.Clear;
    for I := 0 to High(T) do
      lstTopics.Items.Add(T[I].Title);
  finally
    lstTopics.Items.EndUpdate;
  end;
  if lstTopics.Items.Count > 0 then
  begin
    lstTopics.ItemIndex := 0;
    ShowTopic(0);
  end;
end;

procedure TfrmHelp.lstTopicsClick(Sender: TObject);
begin
  if lstTopics.ItemIndex >= 0 then
    ShowTopic(lstTopics.ItemIndex);
end;

procedure TfrmHelp.ShowTopic(Index: Integer);
var
  T: TArray<THelpTopic>;
begin
  T := Topics;
  if (Index >= 0) and (Index <= High(T)) then
  begin
    memBody.Text := T[Index].Body;
    memBody.SelStart := 0;
    memBody.SelLength := 0;
  end;
end;

end.
