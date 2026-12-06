# dbf

DBF of ETH Oberon for [polpo](https://github.com/polpo-system/polpo): the data files of dBASE III
(`.dbf`). `DBFDump.Show name.dbf` lists a table in System.Log, a line per record with the values
separated by tabs; programs read the records and fields with the module DBF.

```
portia.Install dbf
```

## What is here

    src/DBF.Mod              Open, Set, Read: the header, a record, the value of a field
    src/DBFDump.Mod          Show: a table in System.Log
    tools/DBF.Tool           the command and the interface for programs
    test/DBFTest.Mod

Both modules are by ejz (ETH, 1999), from Native Oberon 2.3.6 (the ASCII copies of its
FullInstall); Native Oberon 2.3.7 and Unix Oberon have the same code. The first commit has them
unchanged. They compile with all of polpo's compilers (x86, ARM, ARMv7, RISC-V, MIPS in both byte
orders, PowerPC, 68020). The fields of the types C, D, L and N are read, as before; memo fields
(files of version 83H) are not.

## Changes for polpo

- dBASE marks a deleted record with an asterisk; DBF looked for ESC, so a deleted record was a
  corrupted file and ended the listing of DBFDump.Show.
- Logical fields: Y, N and lowercase letters are read as well as T and F, and `?` or a blank (a
  value never set) reads as false; the other letters made a corrupted file.
- DBFDump.Show writes a number as the field holds it. It went through RealToStr, which writes
  1234567890 as 1.23456789D+09, and the cut after the digits left 1; the half added for rounding
  made -1.23 into -1.22.
- DBFDump.Show leaves a blank date out (it made a date of the year -17776).

## Tests

    DBFTest.Run       26 checks: tables written by the test (each kind of field, a deleted record,
                      blank fields, a field of another type, a broken header, a version other than
                      3) read with DBF and listed with DBFDump

The license is GPL-3 (`LICENSE`); the code comes from ETH Oberon, whose license (`LICENSE.ETH`)
asks to keep its copyright notice and conditions, which `LICENSE.ETH` does.
