% mtangle.ch -- multibyte (UTF-8) support for TANGLE.
% Apply on top of TeX Live's tangle.ch:
%   tie -m mtangle.web tangle.web tangle.ch mtangle.ch
%
% TANGLE keeps replacement texts in |tok_mem| as eight-bit bytes, and a
% byte |>=@'200| starts a two-byte token (an identifier, a module name or
% a module number). A UTF-8 character in a single-quoted or verbatim string
% was therefore taken for such a token. Here every byte |>=@'200| (and
% |raw_mark| itself) inside those strings is stored after an escape byte
% |raw_mark|, and |get_output| returns it unchanged.

@x [1.1] l.70 - MTANGLE: program name and banner
@d my_name=='tangle'
@d banner=='This is TANGLE, Version 4.6'
@y
@d my_name=='mtangle'
@d banner=='This is MTANGLE, Version 4.6-m0.1'
@d raw_mark=@'1 {[MTANGLE] escape for a byte |>=@'200| in a string}
@d app_raw(#)==begin if (#>=@'200)or(#=raw_mark) then app_repl(raw_mark);
  app_repl(#); end {[MTANGLE] append a byte of a string}
@^MTANGLE changes@>
@z

@x [9.87] l.1553 - MTANGLE: get_output returns an escaped byte as it is
a:=tok_mem[zo,cur_byte]; incr(cur_byte);
if a<@'200 then {one-byte token}
@y
a:=tok_mem[zo,cur_byte]; incr(cur_byte);
if a=raw_mark then {a byte of a multibyte character in a string}
  begin a:=tok_mem[zo,cur_byte]; incr(cur_byte); goto found;
  end;
if a<@'200 then {one-byte token}
@z

@x [9.93] l.1657 - MTANGLE: copy an escaped byte inside a macro parameter
  else  begin if b>=@'200 then
@y
  else  begin if b=raw_mark then
      begin app_repl(b);
      b:=tok_mem[zo,cur_byte]; incr(cur_byte);
      end
    else if b>=@'200 then
@z

@x [15.168] l.3015 - MTANGLE: escape bytes of single-quoted strings
begin b:="'";
loop@+  begin app_repl(b);
@y
begin b:="'";
loop@+  begin app_raw(b);
@z

@x [15.169] l.3045 - MTANGLE: escape bytes of verbatim strings
else begin app_repl(buffer[loc]);
@y
else begin app_raw(buffer[loc]);
@z
