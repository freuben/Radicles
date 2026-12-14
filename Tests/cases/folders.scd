// Where each Radicles finds its libraries and files (design note "One Mac, two
// versions", piece 1). A Radicles uses the RadiclesLibs and RadiclesFiles
// folders beside its own folder when they are there; otherwise the places
// used before: the RadiclesLibs Quark and Extensions/RadiclesFiles.
// Radicles.foldersFor(folder) answers the two paths for a Radicles folder;
// these tests try it on made-up folders in the temporary folder.

~radFoldersOld = (
	libPath: Quark("RadiclesLibs").localPath,
	filesPath: Platform.userExtensionDir +/+ "RadiclesFiles"
);

// a made-up parent folder holding a Radicles folder and the given others;
// answers the Radicles folder
~radFoldersMake = {|beside, plainFiles|
	var parent = Platform.defaultTempDir +/+ ("radtest_folders_" ++ 1e8.rand.asInteger);
	~radFoldersParent = parent;
	File.mkdir(parent +/+ "Radicles");
	beside.do{|name| File.mkdir(parent +/+ name) };
	plainFiles.do{|name| File.use(parent +/+ name, "w", {|f| f.write("not a folder") }) };
	parent +/+ "Radicles"
};

~radFoldersClean = {
	~radFoldersParent !? {|p|
		if(p.contains("radtest_folders_"), { ("rm -rf " ++ p.shellQuote).systemCmd });
	};
	~radFoldersParent = nil;
};

// answers true, or what differs
~radFoldersCompare = {|got, libs, files|
	case
	{ got.isNil } { "foldersFor answered nil" }
	{ got[\libPath] != libs } { "libPath: " ++ got[\libPath] ++ ", wanted " ++ libs }
	{ got[\filesPath] != files } { "filesPath: " ++ got[\filesPath] ++ ", wanted " ++ files }
	{ true }
};

~radTest.("folders-both-beside",
	code: { ~radFoldersGot = Radicles.foldersFor(~radFoldersMake.(["RadiclesLibs", "RadiclesFiles"])) },
	check: { ~radFoldersCompare.(~radFoldersGot,
		~radFoldersParent +/+ "RadiclesLibs", ~radFoldersParent +/+ "RadiclesFiles") },
	teardown: { ~radFoldersClean.() }
);

~radTest.("folders-only-libs-beside",
	code: { ~radFoldersGot = Radicles.foldersFor(~radFoldersMake.(["RadiclesLibs"])) },
	check: { ~radFoldersCompare.(~radFoldersGot,
		~radFoldersParent +/+ "RadiclesLibs", ~radFoldersOld[\filesPath]) },
	teardown: { ~radFoldersClean.() }
);

~radTest.("folders-only-files-beside",
	code: { ~radFoldersGot = Radicles.foldersFor(~radFoldersMake.(["RadiclesFiles"])) },
	check: { ~radFoldersCompare.(~radFoldersGot,
		~radFoldersOld[\libPath], ~radFoldersParent +/+ "RadiclesFiles") },
	teardown: { ~radFoldersClean.() }
);

~radTest.("folders-none-beside",
	code: { ~radFoldersGot = Radicles.foldersFor(~radFoldersMake.([])) },
	check: { ~radFoldersCompare.(~radFoldersGot,
		~radFoldersOld[\libPath], ~radFoldersOld[\filesPath]) },
	teardown: { ~radFoldersClean.() }
);

// a plain file with the folder's name is not the folder
~radTest.("folders-plain-files-ignored",
	code: { ~radFoldersGot = Radicles.foldersFor(~radFoldersMake.([], ["RadiclesLibs", "RadiclesFiles"])) },
	check: { ~radFoldersCompare.(~radFoldersGot,
		~radFoldersOld[\libPath], ~radFoldersOld[\filesPath]) },
	teardown: { ~radFoldersClean.() }
);

// a link to a folder counts as the folder (the link keeps its own name)
~radTest.("folders-links-beside",
	code: {
		var folder = ~radFoldersMake.(["real_libs", "real_files"]);
		[["real_libs", "RadiclesLibs"], ["real_files", "RadiclesFiles"]].do{|pair|
			("ln -s " ++ (~radFoldersParent +/+ pair[0]).shellQuote ++ " "
				++ (~radFoldersParent +/+ pair[1]).shellQuote).systemCmd;
		};
		~radFoldersGot = Radicles.foldersFor(folder);
	},
	check: { ~radFoldersCompare.(~radFoldersGot,
		~radFoldersParent +/+ "RadiclesLibs", ~radFoldersParent +/+ "RadiclesFiles") },
	teardown: { ~radFoldersClean.() }
);

// the running Radicles uses the rule for the folder it was compiled from
~radTest.("folders-running-radicles",
	check: {
		var want = Radicles.foldersFor(Radicles.mainPath) ? ();
		var same = ~radFoldersCompare.((libPath: Radicles.libPath, filesPath: Radicles.filesPath),
			want[\libPath], want[\filesPath]);
		case
		{ same != true } { same }
		{ Radicles.soundFilePath != (Radicles.filesPath +/+ "SoundFiles") } { "soundFilePath: " ++ Radicles.soundFilePath }
		{ true }
	}
);
