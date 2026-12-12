// The startup line (design note "One Mac, two versions", piece 2). When
// Radicles starts it posts which version runs and from which folder:
//   Radicles v0.6.0 (stable) · ~/…/RadiclesStable/Radicles
//   Radicles dev (v0.6.0 + 12 changes, a1b2c3d) · ~/…/downloaded-quarks/Radicles
// then the files and libraries in use. Radicles.version answers the first
// line and the call window's title says "Radicles v0.6.0" or "Radicles dev".
//
// The wording is worked out from what git answers (Radicles.versionLine,
// versionWarning, versionTitle, fed with made-up answers); Radicles.askGit
// asks git, tried here on throwaway repositories in the temporary folder.
// The line changes with every commit and every Mac, so it is in no snapshot:
// these tests keep none, and one checks that no snapshot holds it.

~radVerHome = "/Users/someone";
~radVerSC = ~radVerHome +/+ "Library/Application Support/SuperCollider";
~radVerStable = ~radVerSC +/+ "RadiclesStable/Radicles";
~radVerDev = ~radVerSC +/+ "downloaded-quarks/Radicles";

// answers true, or what differs
~radVerSame = {|got, want, what|
	(got == want).if(true, { (what ? "got") ++ ": " ++ got.cs ++ ", wanted " ++ want.cs })
};

// ---- the wording, from git's answers ----

~radTest.("version-line-at-tag",
	snapshot: false,
	check: {
		var info = (failed: false, exact: "v0.6.0", tag: "v0.6.0", count: 0,
			commit: "a1b2c3d", branch: "master", edited: false);
		[
			~radVerSame.(Radicles.versionLine(info, ~radVerStable, ~radVerHome),
				"Radicles v0.6.0 (stable) · ~/Library/Application Support/SuperCollider/RadiclesStable/Radicles", "line"),
			~radVerSame.(Radicles.versionWarning(info, ~radVerStable), nil, "warning"),
			~radVerSame.(Radicles.versionTitle(info), "Radicles v0.6.0", "title")
		].detect{|r| r != true } ? true
	}
);

~radTest.("version-line-after-tag",
	snapshot: false,
	check: {
		var info = (failed: false, exact: nil, tag: "v0.6.0", count: 12,
			commit: "a1b2c3d", branch: "dev", edited: false);
		[
			~radVerSame.(Radicles.versionLine(info, ~radVerDev, ~radVerHome),
				"Radicles dev (v0.6.0 + 12 changes, a1b2c3d) · ~/Library/Application Support/SuperCollider/downloaded-quarks/Radicles", "line"),
			~radVerSame.(Radicles.versionWarning(info, ~radVerDev), nil, "warning"),
			~radVerSame.(Radicles.versionTitle(info), "Radicles dev", "title")
		].detect{|r| r != true } ? true
	}
);

~radTest.("version-line-one-change-and-branch",
	snapshot: false,
	check: {
		var info = (failed: false, exact: nil, tag: "v0.6.0", count: 1,
			commit: "a1b2c3d", branch: "feature/x", edited: false);
		[
			~radVerSame.(Radicles.versionLine(info, "/elsewhere/Radicles", ~radVerHome),
				"Radicles feature/x (v0.6.0 + 1 change, a1b2c3d) · /elsewhere/Radicles", "line"),
			~radVerSame.(Radicles.versionTitle(info), "Radicles dev", "title")
		].detect{|r| r != true } ? true
	}
);

// a detached commit (no branch) and a repository with no release tag
~radTest.("version-line-no-branch-no-tag",
	snapshot: false,
	check: {
		var info = (failed: false, exact: nil, tag: nil, count: nil,
			commit: "a1b2c3d", branch: nil, edited: false);
		~radVerSame.(Radicles.versionLine(info, ~radVerDev, ~radVerHome),
			"Radicles dev (a1b2c3d) · ~/Library/Application Support/SuperCollider/downloaded-quarks/Radicles", "line")
	}
);

~radTest.("version-line-edited",
	snapshot: false,
	check: {
		var info = (failed: false, exact: nil, tag: "v0.6.0", count: 3,
			commit: "a1b2c3d", branch: "dev", edited: true);
		~radVerSame.(Radicles.versionLine(info, ~radVerDev, ~radVerHome),
			"Radicles dev (v0.6.0 + 3 changes, a1b2c3d) · ~/Library/Application Support/SuperCollider/downloaded-quarks/Radicles · edited", "line")
	}
);

// in the stable folder, anything but a release tag is a warning of its own;
// edits at a release tag have their own warning (next test)
~radTest.("version-line-stable-not-at-tag",
	snapshot: false,
	check: {
		var info = (failed: false, exact: nil, tag: "v0.6.0", count: 2,
			commit: "a1b2c3d", branch: nil, edited: false);
		[
			~radVerSame.(Radicles.versionLine(info, ~radVerStable, ~radVerHome),
				"Radicles dev (v0.6.0 + 2 changes, a1b2c3d) · ~/Library/Application Support/SuperCollider/RadiclesStable/Radicles", "line"),
			~radVerSame.(Radicles.versionWarning(info, ~radVerStable),
				"// !! the stable folder is not at a release tag", "warning"),
			// a folder whose name only contains the word is not the stable folder
			~radVerSame.(Radicles.versionWarning(info, "/x/RadiclesStableOld/Radicles"), nil, "warning elsewhere")
		].detect{|r| r != true } ? true
	}
);

// in the stable folder at a release tag, edits to tracked code are a warning
// too; not at a tag and edited, only the line about the tag is said; outside
// the stable folder edits are only "· edited" on the first line
~radTest.("version-line-stable-edited",
	snapshot: false,
	check: {
		var atTag = (failed: false, exact: "v0.6.0", tag: "v0.6.0", count: 0,
			commit: "a1b2c3d", branch: nil, edited: true);
		var clean = (failed: false, exact: "v0.6.0", tag: "v0.6.0", count: 0,
			commit: "a1b2c3d", branch: nil, edited: false);
		var notAtTag = (failed: false, exact: nil, tag: "v0.6.0", count: 2,
			commit: "a1b2c3d", branch: nil, edited: true);
		[
			~radVerSame.(Radicles.versionLine(atTag, ~radVerStable, ~radVerHome),
				"Radicles v0.6.0 (stable) · ~/Library/Application Support/SuperCollider/RadiclesStable/Radicles · edited", "line"),
			~radVerSame.(Radicles.versionWarning(atTag, ~radVerStable),
				"// !! the stable folder has edits", "warning at tag, edited"),
			~radVerSame.(Radicles.versionWarning(clean, ~radVerStable), nil, "warning at tag, clean"),
			~radVerSame.(Radicles.versionWarning(notAtTag, ~radVerStable),
				"// !! the stable folder is not at a release tag", "warning not at tag, edited"),
			~radVerSame.(Radicles.versionWarning(atTag, ~radVerDev), nil, "warning outside the stable folder, at tag"),
			~radVerSame.(Radicles.versionWarning(notAtTag, ~radVerDev), nil, "warning outside the stable folder, not at tag")
		].detect{|r| r != true } ? true
	}
);

~radTest.("version-line-unknown",
	snapshot: false,
	check: {
		var info = (failed: true);
		[
			~radVerSame.(Radicles.versionLine(info, ~radVerStable, ~radVerHome),
				"Radicles (version unknown) · ~/Library/Application Support/SuperCollider/RadiclesStable/Radicles", "line"),
			~radVerSame.(Radicles.versionLine(nil, "/x/Radicles", ~radVerHome),
				"Radicles (version unknown) · /x/Radicles", "line from nil"),
			~radVerSame.(Radicles.versionWarning(info, ~radVerStable), nil, "warning"),
			~radVerSame.(Radicles.versionTitle(info), "Radicles", "title")
		].detect{|r| r != true } ? true
	}
);

~radTest.("version-line-folders",
	snapshot: false,
	check: {
		~radVerSame.(Radicles.foldersLine(
				~radVerSC +/+ "RadiclesStable/RadiclesFiles", ~radVerSC +/+ "RadiclesStable/RadiclesLibs"),
			"files: …/RadiclesStable/RadiclesFiles · libraries: …/RadiclesStable/RadiclesLibs", "line")
	}
);

// ---- asking git, on throwaway repositories ----

~radVerRepo = {
	var dir = Platform.defaultTempDir +/+ ("radtest_version_" ++ 1e8.rand.asInteger);
	~radVerDir = dir;
	File.mkdir(dir);
	dir
};

// runs git in the throwaway repository, as a made-up author
~radVerGit = {|args|
	("cd " ++ ~radVerDir.shellQuote ++ " && git -c user.name=radtest -c user.email=radtest@example.invalid "
		++ "-c commit.gpgsign=false -c tag.gpgsign=false " ++ args ++ " >/dev/null 2>&1").systemCmd
};

~radVerWrite = {|name, text| File.use(~radVerDir +/+ name, "w", {|f| f.write(text) }) };

// a repository with one commit, tagged
~radVerTagged = {|tag = "v0.1.0"|
	~radVerRepo.();
	~radVerGit.("init -q");
	~radVerWrite.("code.sc", "a");
	~radVerGit.("add code.sc");
	~radVerGit.("commit -q -m one");
	~radVerGit.("tag " ++ tag);
	~radVerGit.("checkout -q -b work");
};

~radVerClean = {
	~radVerDir !? {|d| if(d.contains("radtest_version_"), { ("rm -rf " ++ d.shellQuote).systemCmd }) };
	~radVerDir = nil;
};

// answers true, or the first field that differs; want is [key, value, ...]
// (an Event would drop the keys wanted to be nil)
~radVerFields = {|got, want|
	var bad = want.clump(2).detect{|pair| got[pair[0]] != pair[1] };
	bad.isNil.if(true, { "askGit " ++ bad[0] ++ ": " ++ got[bad[0]].cs ++ ", wanted " ++ bad[1].cs ++ " (all: " ++ got.cs ++ ")" })
};

~radTest.("version-git-no-repository",
	snapshot: false,
	code: { ~radVerGot = Radicles.askGit(~radVerRepo.()) },
	check: { ~radVerFields.(~radVerGot, [\failed, true]) },
	teardown: { ~radVerClean.() }
);

~radTest.("version-git-at-tag",
	snapshot: false,
	code: { ~radVerTagged.(); ~radVerGot = Radicles.askGit(~radVerDir) },
	check: {
		var r = ~radVerFields.(~radVerGot, [\failed, false, \exact, "v0.1.0", \tag, "v0.1.0", \count, 0,
			\branch, "work", \edited, false]);
		case
		{ r != true } { r }
		{ ~radVerGot[\commit].size < 7 } { "commit: " ++ ~radVerGot[\commit].cs }
		{ true }
	},
	teardown: { ~radVerClean.() }
);

~radTest.("version-git-after-tag",
	snapshot: false,
	code: {
		~radVerTagged.();
		~radVerWrite.("code.sc", "b");
		~radVerGit.("commit -q -a -m two");
		~radVerGot = Radicles.askGit(~radVerDir);
	},
	check: { ~radVerFields.(~radVerGot, [\failed, false, \exact, nil, \tag, "v0.1.0", \count, 1,
		\branch, "work", \edited, false]) },
	teardown: { ~radVerClean.() }
);

// changed tracked code is "edited"; a new file that is not tracked is not
~radTest.("version-git-edited",
	snapshot: false,
	code: {
		~radVerTagged.();
		~radVerWrite.("draft.md", "a draft");
		~radVerUntracked = Radicles.askGit(~radVerDir);
		~radVerWrite.("code.sc", "changed");
		~radVerGot = Radicles.askGit(~radVerDir);
	},
	check: {
		var r = ~radVerFields.(~radVerUntracked, [\edited, false, \exact, "v0.1.0"]);
		if(r == true, { ~radVerFields.(~radVerGot, [\failed, false, \edited, true, \exact, "v0.1.0"]) },
			{ "untracked file only: " ++ r })
	},
	teardown: { ~radVerClean.() }
);

// as on dev: the release tag sits on a merge into another branch, so it is
// not behind the commit; the newest release tag is named, and the changes
// are counted from it
~radTest.("version-git-tag-on-other-branch",
	snapshot: false,
	code: {
		~radVerRepo.();
		~radVerGit.("init -q");
		~radVerWrite.("code.sc", "a");
		~radVerGit.("add code.sc");
		~radVerGit.("commit -q -m one");
		~radVerGit.("checkout -q -b release");
		~radVerWrite.("code.sc", "r");
		~radVerGit.("commit -q -a -m release");
		~radVerGit.("tag v0.1.0");
		~radVerWrite.("code.sc", "r2");
		~radVerGit.("commit -q -a -m release2");
		~radVerGit.("tag v0.2.0");
		~radVerGit.("checkout -q -b work HEAD~2");
		~radVerWrite.("code.sc", "w");
		~radVerGit.("commit -q -a -m work");
		~radVerGot = Radicles.askGit(~radVerDir);
	},
	check: { ~radVerFields.(~radVerGot, [\failed, false, \exact, nil, \tag, "v0.2.0", \count, 1,
		\branch, "work", \edited, false]) },
	teardown: { ~radVerClean.() }
);

// a commit on dev from before the newest release (which holds it): the
// release before that is named
~radTest.("version-git-commit-before-newest-tag",
	snapshot: false,
	code: {
		~radVerRepo.();
		~radVerGit.("init -q");
		~radVerWrite.("code.sc", "a");
		~radVerGit.("add code.sc");
		~radVerGit.("commit -q -m one");
		~radVerGit.("checkout -q -b old");
		~radVerWrite.("code.sc", "o");
		~radVerGit.("commit -q -a -m old");
		~radVerGit.("tag v0.1.0");
		~radVerGit.("checkout -q -b work HEAD~1");
		~radVerWrite.("code.sc", "w");
		~radVerGit.("commit -q -a -m work");
		~radVerGit.("checkout -q -b release");
		~radVerWrite.("code.sc", "r");
		~radVerGit.("commit -q -a -m release");
		~radVerGit.("tag v0.2.0");
		~radVerGit.("checkout -q work");
		~radVerGot = Radicles.askGit(~radVerDir);
	},
	check: { ~radVerFields.(~radVerGot, [\failed, false, \exact, nil, \tag, "v0.1.0", \count, 1,
		\branch, "work", \edited, false]) },
	teardown: { ~radVerClean.() }
);

// master merged into dev at v0.1.0 (so that tag is behind the commit), then
// v0.2.0 released on master and not merged: the newer tag is named
~radTest.("version-git-newer-tag-than-merged",
	snapshot: false,
	code: {
		~radVerRepo.();
		~radVerGit.("init -q");
		~radVerWrite.("code.sc", "a");
		~radVerGit.("add code.sc");
		~radVerGit.("commit -q -m one");
		~radVerGit.("checkout -q -b rel");
		~radVerWrite.("rel.sc", "1");
		~radVerGit.("add rel.sc");
		~radVerGit.("commit -q -m rel1");
		~radVerGit.("tag v0.1.0");
		~radVerGit.("checkout -q -b work HEAD~1");
		~radVerGit.("merge -q --no-ff --no-edit rel");
		~radVerWrite.("code.sc", "w");
		~radVerGit.("commit -q -a -m work");
		~radVerGit.("checkout -q rel");
		~radVerWrite.("rel.sc", "2");
		~radVerGit.("commit -q -a -m rel2");
		~radVerGit.("tag v0.2.0");
		~radVerGit.("checkout -q work");
		~radVerGot = Radicles.askGit(~radVerDir);
	},
	// the merge commit and the commit after it
	check: { ~radVerFields.(~radVerGot, [\failed, false, \exact, nil, \tag, "v0.2.0", \count, 2,
		\branch, "work", \edited, false]) },
	teardown: { ~radVerClean.() }
);

// ---- the running Radicles ----

// Radicles.version is the line for the folder it was compiled from; git is
// asked once and the answer kept
~radTest.("version-of-running-radicles",
	snapshot: false,
	check: {
		var line = Radicles.version, where = Radicles.shortFolder(Radicles.mainPath);
		case
		{ line.isString.not } { "Radicles.version answered " ++ line.cs }
		{ line.beginsWith("Radicles ").not } { "line: " ++ line }
		{ line.find(" · " ++ where).isNil } { "folder " ++ where ++ " not in: " ++ line }
		{ Radicles.versionInfo !== Radicles.versionInfo } { "git is asked again on every call" }
		{ true }
	}
);

// no snapshot holds a version line (it would change with every commit)
~radTest.("version-line-in-no-snapshot",
	snapshot: false,
	check: {
		// ") · " is also the form with no tag (a shallow clone): "Radicles dev (abc1234) · …"
		var found = [], read = 0, marks = [" (stable) · ", " changes, ", " change, ", "(version unknown) · ", ") · ", "files: …/"];
		var dir = Radicles.mainPath +/+ "Tests/snapshots";
		var readFile = {|path| var f = File(path, "r"), s = f.readAllString; f.close; read = read + 1; s };
		var walk = {|pn| pn.files.do{|f| if(f.extension == "txt", {
				var s = readFile.(f.fullPath);
				if(marks.any{|m| s.find(m).notNil }, { found = found.add(f.fileName) }) }) };
			pn.folders.do{|sub| walk.(sub) } };
		walk.(PathName(dir));
		case
		{ read == 0 } { "no snapshot was read in " ++ dir }
		{ found.notEmpty } { "a version line in: " ++ found.join(", ") }
		{ true }
	}
);
