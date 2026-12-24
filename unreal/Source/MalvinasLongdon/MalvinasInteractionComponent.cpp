#include "MalvinasInteractionComponent.h"

#include "CollisionQueryParams.h"
#include "Engine/HitResult.h"
#include "Engine/World.h"
#include "GameFramework/Controller.h"
#include "GameFramework/Pawn.h"
#include "MalvinasInteractable.h"

UMalvinasInteractionComponent::UMalvinasInteractionComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
}

void UMalvinasInteractionComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);

	FocusedActor = FindInteractableInView();
}

AActor* UMalvinasInteractionComponent::FindInteractableInView() const
{
	const APawn* Pawn = Cast<APawn>(GetOwner());
	const AController* Controller = Pawn ? Pawn->GetController() : nullptr;
	const UWorld* World = GetWorld();
	if (!Controller || !World)
	{
		return nullptr;
	}

	FVector ViewLocation;
	FRotator ViewRotation;
	Controller->GetPlayerViewPoint(ViewLocation, ViewRotation);

	const FVector TraceEnd = ViewLocation + ViewRotation.Vector() * InteractionDistance;

	FCollisionQueryParams Params;
	Params.AddIgnoredActor(Pawn);

	FHitResult Hit;
	if (!World->LineTraceSingleByChannel(Hit, ViewLocation, TraceEnd, ECC_Visibility, Params))
	{
		return nullptr;
	}

	AActor* HitActor = Hit.GetActor();
	return Cast<IMalvinasInteractable>(HitActor) ? HitActor : nullptr;
}

void UMalvinasInteractionComponent::TryInteract()
{
	if (IMalvinasInteractable* Interactable = Cast<IMalvinasInteractable>(FocusedActor.Get()))
	{
		Interactable->Interact(Cast<APawn>(GetOwner()));
	}
}

FText UMalvinasInteractionComponent::GetFocusedText() const
{
	const IMalvinasInteractable* Interactable = Cast<IMalvinasInteractable>(FocusedActor.Get());
	return Interactable ? Interactable->GetInteractionText() : FText::GetEmpty();
}
