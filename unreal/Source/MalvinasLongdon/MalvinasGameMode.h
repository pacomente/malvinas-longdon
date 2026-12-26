#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "MalvinasGameMode.generated.h"

/** Define qué personaje y qué HUD usa el juego. */
UCLASS()
class MALVINASLONGDON_API AMalvinasGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AMalvinasGameMode();
};
