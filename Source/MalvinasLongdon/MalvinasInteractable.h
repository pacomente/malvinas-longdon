#pragma once

#include "CoreMinimal.h"
#include "UObject/Interface.h"
#include "MalvinasInteractable.generated.h"

class APawn;

UINTERFACE(MinimalAPI, meta = (CannotImplementInterfaceInBlueprint))
class UMalvinasInteractable : public UInterface
{
	GENERATED_BODY()
};

/** Lo implementa todo objeto que se puede usar mirándolo y apretando E. */
class MALVINASLONGDON_API IMalvinasInteractable
{
	GENERATED_BODY()

public:
	/** Se llama cuando el jugador aprieta E mirando el objeto. */
	virtual void Interact(APawn* InstigatorPawn) = 0;

	/** Texto del cartel, por ejemplo "Encender la radio". */
	virtual FText GetInteractionText() const = 0;
};
