MODULE DBFTest;  (** loksh DBFTest.Run: DBF and DBFDump on dBASE III files written here (zq_dbf*.dbf) *)

IMPORT Files, Dates, Texts, Oberon, Out, DBF, DBFDump;

VAR checks, fails: LONGINT; W: Texts.Writer;

PROCEDURE Check(what: ARRAY OF CHAR; ok: BOOLEAN);
BEGIN
  INC(checks);
  IF ~ok THEN INC(fails); Out.String("FAIL "); Out.String(what); Out.Ln END
END Check;

PROCEDURE Int2(VAR R: Files.Rider; i: LONGINT);
BEGIN Files.Write(R, CHR(i MOD 256)); Files.Write(R, CHR(i DIV 256 MOD 256))
END Int2;

PROCEDURE Int4(VAR R: Files.Rider; i: LONGINT);
BEGIN Int2(R, i MOD 10000H); Int2(R, i DIV 10000H)
END Int4;

PROCEDURE Zeros(VAR R: Files.Rider; n: LONGINT);
BEGIN WHILE n > 0 DO Files.Write(R, 0X); DEC(n) END
END Zeros;

PROCEDURE Str(VAR R: Files.Rider; s: ARRAY OF CHAR);
VAR i: LONGINT;
BEGIN i := 0; WHILE s[i] # 0X DO Files.Write(R, s[i]); INC(i) END
END Str;

PROCEDURE Field(VAR R: Files.Rider; name: ARRAY OF CHAR; type: CHAR; width, digits: LONGINT);
VAR i: LONGINT;
BEGIN
  i := 0; WHILE name[i] # 0X DO Files.Write(R, name[i]); INC(i) END;
  Zeros(R, 11 - i); Files.Write(R, type); Zeros(R, 4);
  Files.Write(R, CHR(width)); Files.Write(R, CHR(digits)); Zeros(R, 14)
END Field;

(* the header of a table with the fields NAME C 10, DAY D 8, OPEN L 1, PRICE N 8 2, COUNT N 12 0 and a fifth
  field of the type given *)
PROCEDURE Header(VAR R: Files.Rider; version, last, end: CHAR; records: LONGINT);
VAR fields, width: LONGINT;
BEGIN
  fields := 5; width := 1 + 10 + 8 + 1 + 8 + 12;
  IF last # 0X THEN INC(fields); INC(width, 4) END;
  Files.Write(R, version); Files.Write(R, CHR(126)); Files.Write(R, CHR(12)); Files.Write(R, CHR(6));
  Int4(R, records); Int2(R, 32 + 32 * fields + 1); Int2(R, width); Zeros(R, 20);
  Field(R, "NAME", "C", 10, 0); Field(R, "DAY", "D", 8, 0); Field(R, "OPEN", "L", 1, 0);
  Field(R, "PRICE", "N", 8, 2); Field(R, "COUNT", "N", 12, 0);
  IF last # 0X THEN Field(R, "EXTRA", last, 4, 0) END;
  Files.Write(R, end)
END Header;

PROCEDURE Write(name: ARRAY OF CHAR; version, last, end: CHAR);
VAR F: Files.File; R: Files.Rider;
BEGIN
  F := Files.New(name); Files.Set(R, F, 0);
  Header(R, version, last, end, 6);
  Str(R, " apple     19991231T   12.50  1234567890"); IF last # 0X THEN Str(R, "1.25") END;
  Str(R, "*pear      20000101F    1.00           7"); IF last # 0X THEN Str(R, "2.50") END;
  Str(R, " plum      20260228F   -1.23           0"); IF last # 0X THEN Str(R, "0.00") END;
  Str(R, " fig       19000101y    0.05          42"); IF last # 0X THEN Str(R, "9.99") END;
  Str(R, " quince    20240229N  123.45 -9876543210"); IF last # 0X THEN Str(R, "1.00") END;
  Str(R, " blank             ?                    "); IF last # 0X THEN Str(R, "    ") END;
  Files.Write(R, 1AX);
  Files.Register(F)
END Write;

PROCEDURE Cat(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR);
VAR i, j: LONGINT;
BEGIN
  i := 0; WHILE s[i] # 0X DO INC(i) END;
  j := 0; WHILE (t[j] # 0X) & (i < LEN(s) - 1) DO s[i] := t[j]; INC(i); INC(j) END;
  s[i] := 0X
END Cat;

PROCEDURE Has(s, t: ARRAY OF CHAR): BOOLEAN;
VAR i, j: LONGINT;
BEGIN
  i := 0;
  WHILE s[i] # 0X DO
    j := 0; WHILE (t[j] # 0X) & (s[i + j] = t[j]) DO INC(j) END;
    IF t[j] = 0X THEN RETURN TRUE END;
    INC(i)
  END;
  RETURN FALSE
END Has;

(* the text DBFDump.Show name writes into System.Log *)
PROCEDURE Dump(name: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);
VAR T: Texts.Text; R: Texts.Reader; beg, i: LONGINT; ch: CHAR;
BEGIN
  NEW(T); Texts.Open(T, ""); Texts.WriteString(W, name); Texts.Append(T, W.buf);
  Oberon.Par.text := T; Oberon.Par.pos := 0;
  beg := Oberon.Log.len; DBFDump.Show;
  Texts.OpenReader(R, Oberon.Log, beg); Texts.Read(R, ch); i := 0;
  WHILE ~R.eot & (i < LEN(s) - 1) DO
    IF ch = 0DX THEN ch := "/" ELSIF ch = 9X THEN ch := "|" END;
    s[i] := ch; INC(i); Texts.Read(R, ch)
  END;
  s[i] := 0X
END Dump;

PROCEDURE Run*;
VAR R: DBF.Reader; f: DBF.Field; v: DBF.FieldValue; F: Files.File; s, e: ARRAY 1024 OF CHAR;
BEGIN
  checks := 0; fails := 0;
  Write("zq_dbf.dbf", 03X, 0X, 0DX);
  F := Files.Old("zq_dbf.dbf"); DBF.Open(R, F, 0);
  Check("open", R.res = DBF.Done);
  Check("6 records", R.nRecords = 6);
  f := R.fields;
  Check("the fields", (f # NIL) & (f.name = "NAME") & (f.type = DBF.Character) & (f.next # NIL)
    & (f.next.name = "DAY") & (f.next.type = DBF.Date) & (f.next.next.name = "OPEN")
    & (f.next.next.type = DBF.Logical) & (f.next.next.next.name = "PRICE")
    & (f.next.next.next.type = DBF.Numeric) & (f.next.next.next.digits = 2)
    & (f.next.next.next.next.name = "COUNT") & (f.next.next.next.next.next = NIL));
  DBF.Set(R, 0); Check("record 0", R.res = DBF.Done);
  f := R.fields; DBF.Read(R, f, v);
  Check("a name without its blanks", (R.res = DBF.Done) & (v.character = "apple"));
  f := f.next; DBF.Read(R, f, v);
  Check("a date", (R.res = DBF.Done) & (v.date = Dates.ToDate(1999, 12, 31)));
  f := f.next; DBF.Read(R, f, v); Check("T", (R.res = DBF.Done) & v.logical);
  f := f.next; DBF.Read(R, f, v); Check("12.50", (R.res = DBF.Done) & (ABS(v.numeric - 12.5) < 1.0D-9));
  f := f.next; DBF.Read(R, f, v); Check("1234567890", (R.res = DBF.Done) & (v.numeric = 1234567890.0D0));
  DBF.Set(R, 1); Check("a deleted record", R.res = DBF.RecordDeleted);
  DBF.Set(R, 2); Check("record 2", R.res = DBF.Done);
  f := R.fields.next; DBF.Read(R, f, v); Check("28 February 2026", v.date = Dates.ToDate(2026, 2, 28));
  f := f.next; DBF.Read(R, f, v); Check("F", (R.res = DBF.Done) & ~v.logical);
  f := f.next; DBF.Read(R, f, v); Check("-1.23", (R.res = DBF.Done) & (ABS(v.numeric + 1.23D0) < 1.0D-9));
  DBF.Set(R, 3); f := R.fields.next.next; DBF.Read(R, f, v); Check("y", (R.res = DBF.Done) & v.logical);
  DBF.Set(R, 4); f := R.fields.next.next; DBF.Read(R, f, v); Check("N", (R.res = DBF.Done) & ~v.logical);
  f := f.next.next; DBF.Read(R, f, v); Check("-9876543210", (R.res = DBF.Done) & (v.numeric = -9876543210.0D0));
  DBF.Set(R, 5); f := R.fields.next.next; DBF.Read(R, f, v); Check("?", (R.res = DBF.Done) & ~v.logical);
  f := f.next; DBF.Read(R, f, v); Check("a blank number", (R.res = DBF.Done) & (v.numeric = 0));
  DBF.Set(R, 6); Check("no record 6", R.res = DBF.OutOfRange);
  DBF.Set(R, -1); Check("no record -1", R.res = DBF.OutOfRange);
  Dump("zq_dbf.dbf", s);
  e := "";
  Cat(e, "DBFDump.Show zq_dbf.dbf 6 records//|NAME|DAY|OPEN|PRICE|COUNT//");
  Cat(e, "0|apple| 31.12.1999 00:00:00|TRUE|12.50|1234567890/1record deleted/");
  Cat(e, "2|plum| 28.02.2026 00:00:00|FALSE|-1.23|0/3|fig| 01.01.1900 00:00:00|TRUE|0.05|42/");
  Cat(e, "4|quince| 29.02.2024 00:00:00|FALSE|123.45|-9876543210/");
  Cat(e, "5|blank||FALSE||///");
  Check("DBFDump", s = e);
  Write("zq_dbf2.dbf", 03X, "F", 0DX);
  Dump("zq_dbf2.dbf", s);
  Check("a type DBF does not know", Has(s, "|1234567890|type not supported/1record deleted/")
    & Has(s, "5|blank||FALSE|||type not supported///"));
  Write("zq_dbf3.dbf", 03X, 0X, 0AX);
  F := Files.Old("zq_dbf3.dbf"); DBF.Open(R, F, 0); Check("a header ending in 0AX", R.res = DBF.CorruptedFile);
  Write("zq_dbf4.dbf", 83X, 0X, 0DX);
  F := Files.Old("zq_dbf4.dbf"); DBF.Open(R, F, 0); Check("a version other than 3", R.res = DBF.CorruptedFile);
  Dump("zq_dbf-not-there.dbf", s); Check("a file that is not there", s = "DBFDump.Show zq_dbf-not-there.dbf not found/");
  Out.String("DBFTest: "); Out.Int(checks, 0); Out.String(" checks, "); Out.Int(fails, 0); Out.String(" failed"); Out.Ln
END Run;

BEGIN Texts.OpenWriter(W)
END DBFTest.
