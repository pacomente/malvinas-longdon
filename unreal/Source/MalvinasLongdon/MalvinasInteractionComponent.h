#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "MalvinasInteractionComponent.generated.h"

/** Va en el personaje: busca qué objeto interactuable está mirando el jugador. */
UCLASS(ClassGroup = (Malvinas), meta = (BlueprintSpawnableComponent))
class MALVINASLONGDON_API UMalvinasInteractionComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UMalvinasInteractionComponent();

	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	/** Usa el objeto que se está mirando, si hay alguno. */
	void TryInteract();

	/** Texto del objeto que se está mirando. Vacío si no hay ninguno. */
	FText GetFocusedText() const;

	/** Distancia máxima para interactuar, en centímetros. */
	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Interaccion", meta = (ClampMin = "0"))
	float InteractionDistance = 250.f;

private:
	AActor* FindInteractableInView() const;

	TWeakObjectPtr<AActor> FocusedActor;
};
