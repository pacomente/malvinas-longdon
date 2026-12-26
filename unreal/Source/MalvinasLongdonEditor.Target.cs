using UnrealBuildTool;

public class MalvinasLongdonEditorTarget : TargetRules
{
	public MalvinasLongdonEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("MalvinasLongdon");
	}
}
