package utils;

#if !macro
/**
 * Which build of the game this is, baked in at compile time, so a run log can be matched to the
 * rules it was played under. `NUMBER` is the app version in Project.xml (bump it when the rules
 * change); `COMMIT` is the git commit it was built from (with "+changes" if there were
 * uncommitted edits), so the exact rules can be read back from the repo.
 */
class Version
{
	public static var NUMBER(default, never):String = VersionMacro.appVersion();
	public static var COMMIT(default, never):String = VersionMacro.gitCommit();
	public static var BUILT(default, never):String = VersionMacro.buildDate();

	/** "0.3.0 (abc1234)". */
	public static function label():String
		return '$NUMBER ($COMMIT)';
}

#end

/** Reads the version, commit and date while compiling. */
class VersionMacro
{
	public static macro function appVersion()
	{
		var v = "unknown";
		try
		{
			var xml = sys.io.File.getContent("Project.xml");
			var r = ~/<app [^>]*version="([^"]+)"/;
			if (r.match(xml))
				v = r.matched(1);
		}
		catch (e:Dynamic) {}
		return macro $v{v};
	}

	public static macro function gitCommit()
	{
		var v = "unknown";
		try
		{
			var p = new sys.io.Process("git", ["rev-parse", "--short", "HEAD"]);
			var out = StringTools.trim(p.stdout.readAll().toString());
			if (p.exitCode() == 0 && out != "")
				v = out;
			p.close();
			var s = new sys.io.Process("git", ["status", "--porcelain", "--untracked-files=no"]);
			var changes = StringTools.trim(s.stdout.readAll().toString());
			s.close();
			if (changes != "" && v != "unknown")
				v += "+changes";
		}
		catch (e:Dynamic) {}
		return macro $v{v};
	}

	public static macro function buildDate()
	{
		var d = DateTools.format(Date.now(), "%Y-%m-%d %H:%M");
		return macro $v{d};
	}
}
