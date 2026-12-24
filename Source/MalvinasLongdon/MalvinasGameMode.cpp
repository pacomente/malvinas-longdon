#include "MalvinasGameMode.h"

#include "MalvinasCharacter.h"
#include "MalvinasHUD.h"

AMalvinasGameMode::AMalvinasGameMode()
{
	DefaultPawnClass = AMalvinasCharacter::StaticClass();
	HUDClass = AMalvinasHUD::StaticClass();
}
