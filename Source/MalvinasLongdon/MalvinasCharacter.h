#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "MalvinasCharacter.generated.h"

class UCameraComponent;
class UInputAction;
class UInputMappingContext;
class UMalvinasInteractionComponent;
struct FInputActionValue;

/** Personaje en primera persona: WASD para caminar, mouse para mirar, E para interactuar. */
UCLASS()
class MALVINASLONGDON_API AMalvinasCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	AMalvinasCharacter();

	virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

	const UMalvinasInteractionComponent* GetInteraction() const { return Interaction; }

private:
	/** Crea las acciones y teclas por código, para no tener que armarlas en el editor. */
	void CreateInput();

	void Move(const FInputActionValue& Value);
	void Look(const FInputActionValue& Value);
	void Interact();

	UPROPERTY(VisibleAnywhere, Category = "Camara")
	TObjectPtr<UCameraComponent> Camera;

	UPROPERTY(VisibleAnywhere, Category = "Interaccion")
	TObjectPtr<UMalvinasInteractionComponent> Interaction;

	UPROPERTY(Transient)
	TObjectPtr<UInputMappingContext> InputContext;

	UPROPERTY(Transient)
	TObjectPtr<UInputAction> MoveAction;

	UPROPERTY(Transient)
	TObjectPtr<UInputAction> LookAction;

	UPROPERTY(Transient)
	TObjectPtr<UInputAction> InteractAction;
};
