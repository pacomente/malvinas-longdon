using UnrealBuildTool;

public class MalvinasLongdonTarget : TargetRules
{
	public MalvinasLongdonTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("MalvinasLongdon");
	}
}
