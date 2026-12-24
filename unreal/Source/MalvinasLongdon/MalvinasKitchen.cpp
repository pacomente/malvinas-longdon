#include "MalvinasKitchen.h"

#include "Components/PointLightComponent.h"
#include "Components/PostProcessComponent.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	const FLinearColor WallColor(0.45f, 0.40f, 0.30f);
	const FLinearColor TileColor(0.60f, 0.56f, 0.46f);
	const FLinearColor FloorColor(0.16f, 0.09f, 0.06f);
	const FLinearColor WoodColor(0.10f, 0.05f, 0.025f);
	const FLinearColor DoorColor(0.38f, 0.33f, 0.24f);
	const FLinearColor TableclothColor(0.50f, 0.27f, 0.12f);
	const FLinearColor EnamelColor(0.65f, 0.63f, 0.58f);
	const FLinearColor MetalColor(0.25f, 0.25f, 0.26f);
	const FLinearColor ShutterColor(0.20f, 0.20f, 0.18f);
	const FLinearColor OutsideColor(0.20f, 0.30f, 0.50f);
}

AMalvinasKitchen::AMalvinasKitchen()
{
	PrimaryActorTick.bCanEverTick = false;

	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CylinderMesh(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> ConeMesh(TEXT("/Engine/BasicShapes/Cone.Cone"));

	BuildRoom(CubeMesh.Object);
	BuildFurniture(CubeMesh.Object, CylinderMesh.Object);
	BuildLights(CylinderMesh.Object, ConeMesh.Object);
}

void AMalvinasKitchen::AddPart(FName Name, UStaticMesh* Shape, const FVector& Center, const FVector& Size, const FLinearColor& Color)
{
	UStaticMeshComponent* Part = CreateDefaultSubobject<UStaticMeshComponent>(Name);
	Part->SetupAttachment(RootComponent);
	Part->SetStaticMesh(Shape);
	Part->SetRelativeLocation(Center);
	Part->SetRelativeScale3D(Size / 100.0);
	Parts.Emplace(Part, Color);
}

void AMalvinasKitchen::BuildRoom(UStaticMesh* Cube)
{
	// Cuarto de 400 x 400 y 270 de alto. X positivo es la pared del fondo; Y negativo, la izquierda.
	AddPart(TEXT("Floor"), Cube, FVector(0, 0, -5), FVector(420, 420, 10), FloorColor);
	AddPart(TEXT("Ceiling"), Cube, FVector(0, 0, 275), FVector(420, 420, 10), WallColor);
	AddPart(TEXT("WallLeft"), Cube, FVector(0, -205, 135), FVector(420, 10, 270), WallColor);
	AddPart(TEXT("WallRight"), Cube, FVector(0, 205, 135), FVector(420, 10, 270), WallColor);
	AddPart(TEXT("WallDoor"), Cube, FVector(-205, 0, 135), FVector(10, 400, 270), WallColor);
	AddPart(TEXT("Door"), Cube, FVector(-199, 0, 102), FVector(4, 80, 204), DoorColor);

	// Pared del fondo, con el hueco de la ventana: Y de -160 a -40, Z de 100 a 210.
	AddPart(TEXT("WallBackBelow"), Cube, FVector(205, 0, 50), FVector(10, 400, 100), WallColor);
	AddPart(TEXT("WallBackAbove"), Cube, FVector(205, 0, 240), FVector(10, 400, 60), WallColor);
	AddPart(TEXT("WallBackLeft"), Cube, FVector(205, -180, 155), FVector(10, 40, 110), WallColor);
	AddPart(TEXT("WallBackRight"), Cube, FVector(205, 80, 155), FVector(10, 240, 110), WallColor);
	AddPart(TEXT("Tiles"), Cube, FVector(199.5, 80, 75), FVector(1, 240, 150), TileColor);

	// Persiana entreabierta: tablitas de 7 cm con 1,5 cm de luz, y abierta abajo.
	for (int32 Index = 0; Index < 9; ++Index)
	{
		const FName SlatName(*FString::Printf(TEXT("Slat%d"), Index));
		AddPart(SlatName, Cube, FVector(206, -100, 206.5 - 8.5 * Index), FVector(2, 120, 7), ShutterColor);
	}

	// Fondo azul que se ve por la ventana.
	AddPart(TEXT("Outside"), Cube, FVector(400, -100, 150), FVector(10, 600, 500), OutsideColor);
}

void AMalvinasKitchen::BuildFurniture(UStaticMesh* Cube, UStaticMesh* Cylinder)
{
	// Mesa: la tapa queda a 75 cm del piso.
	AddPart(TEXT("TableTop"), Cube, FVector(40, 0, 73.5), FVector(90, 140, 3), TableclothColor);
	AddPart(TEXT("TableLeg0"), Cube, FVector(2, -63, 36), FVector(6, 6, 72), WoodColor);
	AddPart(TEXT("TableLeg1"), Cube, FVector(2, 63, 36), FVector(6, 6, 72), WoodColor);
	AddPart(TEXT("TableLeg2"), Cube, FVector(78, -63, 36), FVector(6, 6, 72), WoodColor);
	AddPart(TEXT("TableLeg3"), Cube, FVector(78, 63, 36), FVector(6, 6, 72), WoodColor);

	// Mate y pava.
	AddPart(TEXT("Mate"), Cylinder, FVector(45, 22, 80), FVector(9, 9, 10), WoodColor);
	AddPart(TEXT("Kettle"), Cylinder, FVector(60, 42, 83), FVector(18, 18, 16), MetalColor);

	// Sillas del padre (izquierda) y de la madre (derecha).
	AddPart(TEXT("ChairLeftSeat"), Cube, FVector(40, -95, 23), FVector(40, 40, 46), WoodColor);
	AddPart(TEXT("ChairLeftBack"), Cube, FVector(40, -113, 68), FVector(40, 4, 44), WoodColor);
	AddPart(TEXT("ChairRightSeat"), Cube, FVector(40, 95, 23), FVector(40, 40, 46), WoodColor);
	AddPart(TEXT("ChairRightBack"), Cube, FVector(40, 113, 68), FVector(40, 4, 44), WoodColor);

	// Contra la pared del fondo: estante, calefón y cocina.
	AddPart(TEXT("Shelf"), Cube, FVector(190, 30, 165), FVector(20, 70, 3), WoodColor);
	AddPart(TEXT("WaterHeater"), Cylinder, FVector(178, 110, 190), FVector(40, 40, 75), EnamelColor);
	AddPart(TEXT("Stove"), Cube, FVector(170, 165, 44), FVector(55, 60, 88), EnamelColor);
}

void AMalvinasKitchen::BuildLights(UStaticMesh* Cylinder, UStaticMesh* Cone)
{
	// La pantalla de la lámpara tapa la luz hacia arriba.
	AddPart(TEXT("LampCord"), Cylinder, FVector(40, 0, 232), FVector(2, 2, 76), MetalColor);
	AddPart(TEXT("LampShade"), Cone, FVector(40, 0, 185), FVector(45, 45, 20), MetalColor);

	LampLight = CreateDefaultSubobject<UPointLightComponent>(TEXT("LampLight"));
	LampLight->SetupAttachment(RootComponent);
	LampLight->SetMobility(EComponentMobility::Movable);
	LampLight->SetRelativeLocation(FVector(40, 0, 172));
	LampLight->IntensityUnits = ELightUnits::Lumens;
	LampLight->SetIntensity(700.f);
	LampLight->SetLightColor(FLinearColor(1.f, 0.62f, 0.30f));
	LampLight->SetAttenuationRadius(600.f);

	DawnLight = CreateDefaultSubobject<UPointLightComponent>(TEXT("DawnLight"));
	DawnLight->SetupAttachment(RootComponent);
	DawnLight->SetMobility(EComponentMobility::Movable);
	DawnLight->SetRelativeLocation(FVector(300, -100, 170));
	DawnLight->IntensityUnits = ELightUnits::Lumens;
	DawnLight->SetIntensity(500.f);
	DawnLight->SetLightColor(FLinearColor(0.25f, 0.45f, 1.f));
	DawnLight->SetAttenuationRadius(700.f);

	Exposure = CreateDefaultSubobject<UPostProcessComponent>(TEXT("Exposure"));
	Exposure->SetupAttachment(RootComponent);
	Exposure->bUnbound = true;
	Exposure->Settings.bOverride_AutoExposureMinBrightness = true;
	Exposure->Settings.AutoExposureMinBrightness = 4.5f;
	Exposure->Settings.bOverride_AutoExposureMaxBrightness = true;
	Exposure->Settings.AutoExposureMaxBrightness = 4.5f;
}

void AMalvinasKitchen::OnConstruction(const FTransform& Transform)
{
	Super::OnConstruction(Transform);
	ApplyColors();
}

void AMalvinasKitchen::BeginPlay()
{
	Super::BeginPlay();
	ApplyColors();
}

void AMalvinasKitchen::ApplyColors()
{
	UMaterialInterface* BaseMaterial = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	if (!BaseMaterial)
	{
		return;
	}

	for (const TPair<UStaticMeshComponent*, FLinearColor>& Part : Parts)
	{
		if (UMaterialInstanceDynamic* Material = Part.Key->CreateDynamicMaterialInstance(0, BaseMaterial))
		{
			Material->SetVectorParameterValue(TEXT("Color"), Part.Value);
		}
	}
}
