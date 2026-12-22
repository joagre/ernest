# The blocks a bare shell cannot run

This file lists the blocks of the site's pages that a bare `ern shell` cannot run. The list names each block by the address of its page and its first line, and a transcript by its first input. The site's generator gives each of these blocks the Copy button alone, as the site's design says in *The live shell*. The test `test/ern_site_shell_tests.erl` pastes into a bare shell every block the site offers the shell, and every block listed here. The test holds this list equal to what it finds, and `make site-unrunnable` writes the list again.

- `/guide/1.html` `export fn main() : Unit =`
- `/guide/2.html` `let name = "Bob"`
- `/guide/8.html` `type Session = Arrived(line : Bytes, reply : Reply(Unit)) | Ended | Ticked(Int)`
- `/man/stdlib/io.html` `match Io.read() {`
- `/man/stdlib/io.html` `match Io.readLine() {`
- `/man/stdlib/os.html` `match Os.arguments {`
- `/man/stdlib/os.html` `{`
- `/man/stdlib/terminal.html` `match Terminal.subscribe(fn(event) = event) {`
- `/why/` `type FirstMsg = Meet(Address(SecondMsg)) | AskFirst(Reply(Int))`
- `/why/` `type MainMsg = Done`
