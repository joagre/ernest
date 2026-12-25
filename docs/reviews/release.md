# The review before a release

What a release runs to be ready, and nothing else. Between releases an item closes on the check CLAUDE.md's *The work* gives it. A review runs before a release, and when the user asks; each finding is fixed, planned, or dropped, and the commit messages say which. A full review, every reader over the whole of its area, runs seldom, as [`full.md`](full.md) says.

**A patch** runs less, since each of its items was read back and passed `make test-full` in its commit (the log's *A Patch's Review*):

- steps 1, 4, 5 and 6 whole;
- of step 2, `make sections` and the projects' tests, and each other check only where the patch changed what that check runs;
- of step 3, the round and these readers:
  - K over the report's diff;
  - C over each part where the patch added a process, a protocol or a table of state;
  - S over what changed in the places its brief names;
  - W over what changed in what it measures.

**A minor** runs step 3's reader of the known issues whatever else its review runs, the patch rule's steps among them (the log's *The Known Issues Read at Each Minor*).

Where no bench runs, neither does `make bench-release`: the minor's release run stays the reference, and the figure in `guide/why.md` stands.

1. **A fresh clone builds and passes:** `git clone`, then `make` and `make test-full`, in a directory of its own, on a machine running nothing else, before the readers start. `make test-full` installs into a scratch prefix and from the release archive, and runs from there (`installation_test_`, [`design/install.md`](../design/install.md)).

   The code's readers start from four listings made in that clone. `make sizes` lists each module's lines and its growth, and `make clones` the code repeated. `make restated` lists the comments that restate the report, and `make slowest` the slowest tests. `make lengths`, `make terms`, `make citations`, `make unchecked` and `make edits` are made there too, and each listing is handed to the readers whose brief starts from it, since a reader runs no `make` target.
2. **Seven checks**, over the commit the review starts on. Once the findings are made, `make sections`, the projects' tests and `make bench` run again over the release's commit. `make load` runs again where the round changed the runtime, and `make sanitize` where it changed the helper. Dialyzer runs in the clone's full run. The checks are:
   - `make sanitize`, the helper in C under Clang's analyzer and the sanitizers.
   - `make load`, the loads of [`memory_checks.md`](../memory_checks.md).
   - `make service`, a program started, stopped and started again by the host's service manager, whose launchd checks run only on a Mac, and on the first one at hand.
   - `make sections`, which names a section of the report no test cites, and names only a section of a milestone not yet built, which that milestone's item names.
   - `make test-browser`, the site's client in a headless Chrome. The test's client is a stub, so the panel is run against a real shell by hand too, on a server of the site's. A session is started, a block pasted and loaded, a transcript's input pasted, and Stop, Restart and the warning are tried.
   - The projects' tests: `make test` of ernest-template and of each package `site/package.conf` names. Each runs in a clone of its `main` with its submodules and the archives its `lib/` asks for, and `ERN=` the checkout's `bin/ern`. A case that fails is a finding, decided before the tag, and the project's message names it (the log's *The Projects' Tests Before the Tag, Decided*).
   - `make bench`, three runs with the machine idle. The median of each row's ratio to Erlang's is no worse than in the rows the log last recorded, and the log's entry for this review then holds the rows.

     Then, over the release's commit, `make bench-release` keeps the last of its three runs as the release's run, the second reference every later run is compared with. From it the figures in `guide/why.md` are written again: the cost of a spawn, of a send, of a call and of a foreign call.

     The release's run lives in `test/build/bench/release/`, on the machine that ran it, and goes with `make clean`. A machine without one runs `make bench-release` over its own first run.
3. **The readers** of [`full.md`](full.md), run as it runs them, with its briefs:
   - **The report:** P, the principles, and K, the cold reader, over the report's diff since the last release, where that release's review read the report whole or read its diff. Otherwise they read the whole report. [`full.md`](full.md) reads an area a release review read whole the same way (the log's *The Report's Readers Read the Diff*).
   - **A newcomer:** N, with a program no earlier newcomer wrote.
   - **The skeptics:** L and M, the Erlang and the Gleam programmer, over `README.md`, `guide/why.md`, the tour and `guide/faq.md`, and the guide's chapters that changed since the last release.
   - **The first reader:** F over each paragraph of its pages that changed since the last release. Each is read whole, so that a paragraph that grew one sentence at a time is read as its reader meets it.
   - **The code:** C and E in their parts, each part over what changed in it since the last release, or since the last full review where that is later. A part with no change is not read. S is a reader of its own, over what changed in what it reads.
   - **The costs:** W over each job and function whose code changed since the last release, measuring its peak and its time against its input.
   - **The guide:** U, when a rule of the report changed since the last release, over the sections of the guide that teach what changed.
   - **The argument:** K, when a rule [`soundness.md`](../soundness.md) covers changed since the last release, over the argument's paragraphs for those rules beside the report's sections: every step that does not follow from the rule it cites.
   - **The known issues:** one reader over each line of [`known_issues.md`](../known_issues.md) against the code at the commit the review starts on, a probe run where reading leaves a line open. After the reading, each line is still true, a fixed one is gone, and one whose kind has a way out is sent that way (the log's *What Becomes of a Known Issue*).
   - **The round:** K, once the findings are fixed and the release's commit is made (step 5, up to the tag). It reads the diff, from the commit the review started on to the release's commit, of the report, the guide, the tour, `README.md` and the release's section of `CHANGES.md`. These are the lines the review's own fixes wrote and no reader has read.

     A second round reads only the lines the first round's fixes wrote, and the session reads back what the second round fixes. A third runs only on the user's word (the log's *The Release Review Read Back* and *The Round's Own Fixes, Read*).

4. **The findings:** the lines are sorted as [`full.md`](full.md)'s *The findings* says, with one difference: a matter of clarity that is not `fix` is dropped. The round runs as its *How it runs* says, smaller. A `decide` line is argued as CLAUDE.md's *Who decides* says, after the log is searched for the decision it may sharpen and the program that shows it is run.

   A name a reader lists is decided after the word is searched across the report, the code and the shell, never from its module alone. Where it means something else anywhere in Ernest, the two meanings are weighed on §0's principles. A word may carry two where a reader who knows Ernest first keeps them apart. The log names the principle that decided and the other meaning the verdict weighed.
5. **The release:**
   - `VERSION` names the release. `make version V=x.y.z` set it once the last release was tagged, and a release of another version, a patch, sets it now. The target sets `VERSION` and every line the tests hold to it, which `tools/version.sh`'s header lists.
   - Where the release is a patch, the library's listings, the form's version (Appendix H) and the protocol's version are unchanged since the minor, which the tests hold. The type of each foreign declaration of the shell's under `src/shell/` is unchanged too, read against the minor's tag. They must be, since two patch levels stand on one floor and a shell of one runs on a node of the other (report §8.7, §11.2).
   - Every module of `src/stdlib/` and `src/libs/` that appeared since the last release ends its doc block with its `since`. So does every exported declaration that appeared since then in a module older than the declaration (Appendix E.0 shape rule 6). `make test` holds the shape and the versions.
   - The About text of the repository on GitHub follows the opening of `README.md`, and no test holds it.
   - The release is named in `README.md`'s *Installing*, its two download links and the archive's name. `make version` leaves these as they are, since between releases they name the newest one out.
   - The release's section of `CHANGES.md`, first in the file, is committed before the tag. It is the release's note, in the form below, which a test holds. Between releases it stands headed `## x.y.z, unreleased`, each item's build writing its lines in its commit, and the release dates the heading and writes what the release is. The release step copies it as the notes of the release on GitHub, so that the note is written once (the log's *A Release Carries No History* and *The Release Cleanup*).
   - The tag is signed, `git tag -s vVERSION`, on the commit of the last round's fixes (step 3), with an SSH key GitHub holds as a signing key, so that GitHub marks it verified.
   - Once the tag is pushed, each open issue of the tracker that the release answers is closed with a comment, as [`clean_room.md`](../clean_room.md)'s *The answer* has it. The comment names the release and the section where the issue's answer is read.
   - Then the archive `make release` writes at the tag, `ern-VERSION.tar.gz`, and its checksum, `ern-VERSION.tar.gz.sha256`, are both published beside the tag, since an archive made before the tag says its commit (§11.7).
   - Once the tag is made, `make version V=<next minor>.0` runs and is committed at once. `VERSION` then names the release the checkout works toward, and a development build says `0.8.0-dev` while 0.7.0 is the latest release.
   - Once ernest-httpd has released on the new release, the site is built from the tag and deployed with the new Ernest, the server and the image, as [`site/deploy/README.md`](../../site/deploy/README.md) says. The shell a visitor starts is then the release the pages describe. The deploy is on the user's word.

     A patch waits on no release of ernest-httpd: its deploy is the site built from its tag and the image from its archive, and the server stays as it runs.

   The section restates no change, and its date stands in its heading and nowhere else. It says:
   - what the release is, in words, naming no milestone, review or log entry, since a reader of the notes is a user;
   - what a program written for the previous release changes, which is the reader's next step and no history;
   - that until 1.0 a release may refuse a program the previous release accepted, and that the release's report is what holds;
   - the report's diff between the last release's tag and this one's, `git diff v0.2.0 v0.3.0 -- report/` for 0.3.0;
   - and what changed, one line a change naming the report's section or Appendix E's entry where it is read, and nothing else.
6. **OTP's release notes and the issues' states**, read beside the checks, before the findings are made. The notes of each OTP release since the last review, and each issue's state on OTP's tracker, are read against the issue numbers in [`otp_bugs.md`](../otp_bugs.md).

   A defect OTP has fixed is a finding: its report's first line names the release that fixes it, and the report goes, with the code that meets the defect, once Ernest requires that release. Report 27's code is the emitter's `no_ssa_opt_destructive_update` (`ern_compile:compiled/2`): it goes once a release Ernest requires holds OTP's fix, and so does the half of `literal_grown_in_place_test` that fails when the fix runs it. An issue closed with no fix keeps its report, its first line saying so.

**The models.** The readers run as [`full.md`](full.md)'s *The models* says, and the checks need none. The findings are worked as [`full.md`](full.md)'s *The findings* says. The session runs the release to the tag and the archive; the push, the release on GitHub and its About text wait for the user's word (CLAUDE.md, *What is the user's*).
