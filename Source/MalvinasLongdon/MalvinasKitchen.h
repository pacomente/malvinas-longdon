#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "MalvinasKitchen.generated.h"

class UPointLightComponent;
class UPostProcessComponent;
class UStaticMesh;
class UStaticMeshComponent;

/**
 * Capítulo uno: cocina de La Plata, madrugada del 24 de marzo de 1976.
 * Es una maqueta con formas simples del motor. Sirve para probar tamaños y luces
 * hasta tener modelos. Las medidas están en centímetros y el origen es el centro del piso.
 */
UCLASS()
class MALVINASLONGDON_API AMalvinasKitchen : public AActor
{
	GENERATED_BODY()

public:
	AMalvinasKitchen();

	virtual void OnConstruction(const FTransform& Transform) override;

protected:
	virtual void BeginPlay() override;

private:
	/** Agrega una pieza. Las formas del motor miden 100 cm, así que Size/100 es la escala. */
	void AddPart(FName Name, UStaticMesh* Shape, const FVector& Center, const FVector& Size, const FLinearColor& Color);

	void BuildRoom(UStaticMesh* Cube);
	void BuildFurniture(UStaticMesh* Cube, UStaticMesh* Cylinder);
	void BuildLights(UStaticMesh* Cylinder, UStaticMesh* Cone);
	void ApplyColors();

	/** Lámpara cálida sobre la mesa. */
	UPROPERTY(VisibleAnywhere, Category = "Cocina")
	TObjectPtr<UPointLightComponent> LampLight;

	/** Luz azul de la madrugada, del otro lado de la persiana. */
	UPROPERTY(VisibleAnywhere, Category = "Cocina")
	TObjectPtr<UPointLightComponent> DawnLight;

	/** Deja fija la exposición, para que el motor no aclare solo la escena. */
	UPROPERTY(VisibleAnywhere, Category = "Cocina")
	TObjectPtr<UPostProcessComponent> Exposure;

	/** Se llena en el constructor de cada instancia, por eso no es una propiedad. */
	TArray<TPair<UStaticMeshComponent*, FLinearColor>> Parts;
};
