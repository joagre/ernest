# The review before a release

What a release runs to be ready, and nothing else. Between releases an item closes on the check CLAUDE.md's *The work* gives it. A review runs before a release, and when the user asks; each finding is fixed, planned, or dropped, and the commit messages say which. A full review, every reader over the whole of its area, runs seldom, as [`full.md`](full.md) says.

**A patch** runs less, since each of its items was read back and passed `make test-full` in its commit (the log's *A Patch's Review*):

- steps 1, 4, 5 and 6 whole;
- of step 2, `make sections`, and each other check only where the patch changed what that check runs;
- of step 3, K over the report's diff, C over each part where the patch added a process, a protocol or a table of state, S over what changed in the places its brief names, W over what changed in what it measures, and the round.

**A minor** runs step 3's reader of the known issues whatever else its review runs, the patch rule's steps among them (the log's *The Known Issues Read at Each Minor*).

Where no bench runs, neither does `make bench-release`: the minor's release run stays the reference, and the figure in `guide/why.md` stands.

1. **A fresh clone builds and passes:** `git clone`, then `make` and `make test-full`, in a directory of its own, on a machine running nothing else, before the readers start. `make test-full` installs into a scratch prefix and from the release archive, and runs from there (`installation_test_`, [`design/install.md`](../design/install.md)). In that clone `make sizes` lists each module's lines and its growth, `make clones` the code repeated, `make restated` the comments that restate the report, and `make slowest` the slowest tests, which the code's readers start from. `make lengths`, `make terms`, `make citations`, `make unchecked` and `make edits` are made there too, and each listing is handed to the readers whose brief starts from it, since a reader runs no `make` target.
2. **Six checks**, over the commit the review starts on; once the findings are made, `make sections` and `make bench` run again over the release's commit, `make load` where the round changed the runtime and `make sanitize` where it changed the helper; dialyzer runs in the clone's full run:
   - `make sanitize`, the helper in C under Clang's analyzer and the sanitizers;
   - `make load`, the loads of [`memory_checks.md`](../memory_checks.md);
   - `make service`, a program started, stopped and started again by the host's service manager, whose launchd checks run only on a Mac, and on the first one at hand;
   - `make sections`, which names a section of the report no test cites, and names only a section of a milestone not yet built, which that milestone's item names;
   - `make test-browser`, the site's client in a headless Chrome; and the panel against a real shell by hand on a server of the site's, a session started, a block pasted and loaded, a transcript's input pasted, Stop, Restart and the warning, since the test's client is a stub;
   - and `make bench`, three runs with the machine idle, the median of each row's ratio to Erlang's no worse than the rows the log last recorded, which the log's entry for this review then holds; then, over the release's commit, `make bench-release`, which keeps the last of its three as the release's run, the second reference every later run is compared with, and from which the figures in `guide/why.md` of a spawn's cost, a send's, a call's and a foreign call's are written again; it lives in `test/build/bench/release/`, on the machine that ran it, goes with `make clean`, and a machine without one runs `make bench-release` over its own first run.
3. **The readers** of [`full.md`](full.md), run as it runs them, with its briefs:
   - **The report:** P, the principles, and K, the cold reader, over the report's diff since the last release, whose review read the report whole or read its diff, and over the whole report otherwise, as [`full.md`](full.md) reads an area a release review read whole (the log's *The Report's Readers Read the Diff*).
   - **A newcomer:** N, with a program no earlier newcomer wrote.
   - **The skeptics:** L and M, the Erlang and the Gleam programmer, over `README.md`, `guide/why.md`, the tour and `guide/faq.md`, and the guide's chapters that changed since the last release.
   - **The first reader:** F over each paragraph of its pages that changed since the last release, read whole, so that a paragraph that grew one sentence at a time is read as its reader meets it.
   - **The code:** C and E in their parts, each part over what changed in it since the last release, or since the last full review where that is later, and a part with no change unread; and S, a reader of its own, over what changed in what it reads.
   - **The costs:** W over each job and function whose code changed since the last release, measuring its peak and its time against its input.
   - **The guide:** U, when a rule of the report changed since the last release, over the sections of the guide that teach what changed.
   - **The argument:** K, when a rule [`soundness.md`](../soundness.md) covers changed since the last release, over the argument's paragraphs for those rules beside the report's sections: every step that does not follow from the rule it cites.
   - **The known issues:** one reader over each line of [`known_issues.md`](../known_issues.md) against the code at the commit the review starts on, a probe run where reading leaves a line open: each line still true, a fixed one gone, and one whose kind has a way out sent that way (the log's *What Becomes of a Known Issue*).
   - **The round:** K, once the findings are fixed and the release's commit is made (step 5, up to the tag), over the diff from the commit the review started on to the release's commit of the report, the guide, the tour, `README.md` and the release's section of `CHANGES.md`: the lines the review's own fixes wrote and no reader has read. A second round reads only the lines the first round's fixes wrote, and the session reads back what the second round fixes; a third runs only on the user's word (the log's *The Release Review Read Back* and *The Round's Own Fixes, Read*).

4. **The findings:** the lines are sorted as [`full.md`](full.md)'s *The findings* says, with one difference: a matter of clarity that is not `fix` is dropped. The round runs as its *How it runs* says, smaller. A `decide` line is argued as CLAUDE.md's *Who decides* says, after the log is searched for the decision it may sharpen and the program that shows it is run.

   A name a reader lists is decided after the word is searched across the report, the code and the shell, never from its module alone. Where it means something else anywhere in Ernest, the two meanings are weighed on §0's principles, a word carrying two where a reader who knows Ernest first keeps them apart, and the log names the principle that decided and the other meaning the verdict weighed.
5. **The release:**
   - `VERSION` naming the release, which `make version V=x.y.z` set once the last release was tagged, and which a release of another version, a patch, sets now: the target sets `VERSION` and every line the tests hold to it, which `tools/version.sh`'s header lists;
   - where the release is a patch, the library's listings, the form's version (Appendix H) and the protocol's version unchanged since the minor, which the tests hold, and the type of each foreign declaration of the shell's under `src/shell/`, read against the minor's tag, since two patch levels stand on one floor and a shell of one runs on a node of the other (report §8.7, §11.2);
   - every module of `src/stdlib/` and `src/libs/` that appeared since the last release ending its doc block with its `since`, and every exported declaration that appeared since in a module older than it, with its own (Appendix E.0 shape rule 6, whose shape and versions `make test` holds);
   - the About text of the repository on GitHub, which follows the opening of `README.md`, and which no test holds;
   - the release named in `README.md`'s *Installing*, its two download links and the archive's name, which `make version` leaves as they are, since between releases they name the newest one out;
   - the release's section of `CHANGES.md`, first in the file, committed before the tag, which is the release's note, in the form below, which a test holds. Between releases it stands headed `## x.y.z, unreleased`, each item's build writing its lines in its commit, and the release dates the heading and writes what the release is. The release step copies it as the notes of the release on GitHub, so that the note is written once (the log's *A Release Carries No History* and *The Release Cleanup*);
   - the tag, signed, `git tag -s vVERSION`, on the commit of the last round's fixes (step 3), with an SSH key GitHub holds as a signing key, so that GitHub marks it verified;
   - once the tag is pushed, each open issue of the tracker that the release answers closed with a comment that names the release and the section where its answer is read, as [`clean_room.md`](../clean_room.md)'s *The answer* has it;
   - then the archive `make release` writes at the tag, `ern-VERSION.tar.gz`, and its checksum, `ern-VERSION.tar.gz.sha256`, both published beside the tag, since an archive made before the tag says its commit (§11.7);
   - once the tag is made, `make version V=<next minor>.0`, committed at once, so that `VERSION` names the release the checkout works toward and a development build says `0.8.0-dev` while 0.7.0 is the latest release;
   - and once ernest-httpd has released on the new release, the site built from the tag and deployed with the new Ernest, the server and the image, as [`site/deploy/README.md`](../../site/deploy/README.md) says, so that the shell a visitor starts is the release the pages describe, the deploy on the user's word.

   The section restates no change, and its date stands in its heading and nowhere else. It says:
   - what the release is, in words, naming no milestone, review or log entry, since a reader of the notes is a user;
   - what a program written for the previous release changes, which is the reader's next step and no history;
   - that until 1.0 a release may refuse a program the previous release accepted, and that the release's report is what holds;
   - the report's diff between the last release's tag and this one's, `git diff v0.2.0 v0.3.0 -- report/` for 0.3.0;
   - and what changed, one line a change naming the report's section or Appendix E's entry where it is read, and nothing else.
6. **OTP's release notes and the issues' states**, read beside the checks, before the findings are made: the notes of each OTP release since the last review, and each issue's state on OTP's tracker, against the issue numbers in [`otp_bugs.md`](../otp_bugs.md). A defect OTP has fixed is a finding: its report's first line names the release that fixes it, and the report goes, with the code that meets the defect, once Ernest requires that release. Report 27's code is the emitter's `no_ssa_opt_destructive_update` (`ern_compile:compiled/2`): it goes once a release Ernest requires holds OTP's fix, and so does the half of `literal_grown_in_place_test` that fails when the fix runs it. An issue closed with no fix keeps its report, its first line saying so.

**The models.** The readers run as [`full.md`](full.md)'s *The models* says, and the checks need none. The findings are worked as [`full.md`](full.md)'s *The findings* says. The session runs the release to the tag and the archive; the push, the release on GitHub and its About text wait for the user's word (CLAUDE.md, *What is the user's*).
