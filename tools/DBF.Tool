DBF, the data files of dBASE III (.dbf) (ejz, ETH 1999)

  DBFDump.Show name.dbf    System.Log gets the number of records, the names of
                           the fields and then one line per record: its number
                           and the values, separated by tabs

A deleted record shows as "record deleted". Fields of the types C (characters),
D (dates), L (logical) and N (numbers) are read; another type gives "type not
supported" in its place. Memo fields (files of version 83H, with a .dbt file)
are not read: such a file is not opened.

Programs: DBF.Open(R, F, pos) reads the header of the table in the file F at pos,
R.nRecords and R.fields (name, type, digits, next) tell what it holds; then
DBF.Set(R, i) selects the record i (from 0) and DBF.Read(R, field, value) gives
the value of a field in value.character (the text, blanks at the end removed
for C fields), value.date (an Oberon date), value.logical or value.numeric
(a LONGREAL). R.res is DBF.Done, or CorruptedFile, OutOfRange, RecordDeleted,
TypeNotSupported.
