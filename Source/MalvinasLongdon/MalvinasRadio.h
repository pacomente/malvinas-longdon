#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "MalvinasInteractable.h"
#include "MalvinasRadio.generated.h"

class UAudioComponent;
class UPointLightComponent;
class UStaticMeshComponent;

/** Un renglón de subtítulo y cuánto dura en pantalla. */
USTRUCT(BlueprintType)
struct FMalvinasSubtitleLine
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Subtitulos", meta = (MultiLine = "true"))
	FText Text;

	/** Segundos en pantalla. */
	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Subtitulos", meta = (ClampMin = "0.1"))
	float Duration = 4.f;
};

/** Radio que se enciende y se apaga con E. Encendida, muestra sus subtítulos en orden. */
UCLASS()
class MALVINASLONGDON_API AMalvinasRadio : public AActor, public IMalvinasInteractable
{
	GENERATED_BODY()

public:
	AMalvinasRadio();

	virtual void Interact(APawn* InstigatorPawn) override;
	virtual FText GetInteractionText() const override;

protected:
	virtual void EndPlay(const EEndPlayReason::Type EndPlayReason) override;

private:
	void TurnOn();
	void TurnOff();
	void ShowNextLine();
	void ClearSubtitle();

	UPROPERTY(VisibleAnywhere, Category = "Radio")
	TObjectPtr<UStaticMeshComponent> Mesh;

	/** El sonido se elige acá, en la propiedad Sound. Puede quedar vacío. */
	UPROPERTY(VisibleAnywhere, Category = "Radio")
	TObjectPtr<UAudioComponent> AudioComponent;

	/** Luz arriba de la radio: prendida cuando la radio está encendida. */
	UPROPERTY(VisibleAnywhere, Category = "Radio")
	TObjectPtr<UPointLightComponent> DialLight;

	UPROPERTY(EditAnywhere, Category = "Radio")
	TArray<FMalvinasSubtitleLine> Lines;

	bool bIsOn = false;
	int32 NextLine = 0;
	FTimerHandle LineTimer;
};
