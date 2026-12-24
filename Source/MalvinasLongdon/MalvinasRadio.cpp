#include "MalvinasRadio.h"

#include "Components/AudioComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "MalvinasHUD.h"
#include "TimerManager.h"
#include "UObject/ConstructorHelpers.h"

#define LOCTEXT_NAMESPACE "MalvinasRadio"

AMalvinasRadio::AMalvinasRadio()
{
	PrimaryActorTick.bCanEverTick = false;

	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));

	// Un cubo del motor hace de radio hasta que haya un modelo.
	Mesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));
	Mesh->SetupAttachment(RootComponent);
	Mesh->SetRelativeScale3D(FVector(0.15f, 0.4f, 0.25f));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
	if (CubeMesh.Succeeded())
	{
		Mesh->SetStaticMesh(CubeMesh.Object);
	}

	AudioComponent = CreateDefaultSubobject<UAudioComponent>(TEXT("Audio"));
	AudioComponent->SetupAttachment(RootComponent);
	AudioComponent->bAutoActivate = false;

	DialLight = CreateDefaultSubobject<UPointLightComponent>(TEXT("DialLight"));
	DialLight->SetupAttachment(RootComponent);
	DialLight->SetMobility(EComponentMobility::Movable);
	DialLight->SetRelativeLocation(FVector(0.f, 0.f, 25.f));
	DialLight->SetLightColor(FLinearColor(1.f, 0.6f, 0.2f));
	DialLight->SetIntensity(500.f);
	DialLight->SetAttenuationRadius(150.f);
	DialLight->SetVisibility(false);

	// Textos de prueba: se cambian en el editor, en el panel Details.
	FMalvinasSubtitleLine FirstLine;
	FirstLine.Text = LOCTEXT("TestLine1", "[Radio] Primer texto de prueba.");
	Lines.Add(FirstLine);

	FMalvinasSubtitleLine SecondLine;
	SecondLine.Text = LOCTEXT("TestLine2", "[Radio] Segundo texto de prueba.");
	Lines.Add(SecondLine);
}

void AMalvinasRadio::Interact(APawn* InstigatorPawn)
{
	if (bIsOn)
	{
		TurnOff();
	}
	else
	{
		TurnOn();
	}
}

FText AMalvinasRadio::GetInteractionText() const
{
	return bIsOn ? LOCTEXT("TurnOff", "Apagar la radio") : LOCTEXT("TurnOn", "Encender la radio");
}

void AMalvinasRadio::TurnOn()
{
	bIsOn = true;
	DialLight->SetVisibility(true);
	AudioComponent->Play();

	NextLine = 0;
	ShowNextLine();
}

void AMalvinasRadio::TurnOff()
{
	bIsOn = false;
	DialLight->SetVisibility(false);
	AudioComponent->Stop();

	GetWorldTimerManager().ClearTimer(LineTimer);
	ClearSubtitle();
}

void AMalvinasRadio::ShowNextLine()
{
	// Al terminar los textos la radio sigue encendida, sin subtítulos.
	if (!Lines.IsValidIndex(NextLine))
	{
		ClearSubtitle();
		return;
	}

	const FMalvinasSubtitleLine& Line = Lines[NextLine];
	++NextLine;

	const APlayerController* PlayerController = GetWorld()->GetFirstPlayerController();
	if (AMalvinasHUD* HUD = PlayerController ? PlayerController->GetHUD<AMalvinasHUD>() : nullptr)
	{
		HUD->ShowSubtitle(Line.Text);
	}

	GetWorldTimerManager().SetTimer(LineTimer, this, &AMalvinasRadio::ShowNextLine, FMath::Max(Line.Duration, 0.1f), false);
}

void AMalvinasRadio::ClearSubtitle()
{
	const UWorld* World = GetWorld();
	const APlayerController* PlayerController = World ? World->GetFirstPlayerController() : nullptr;
	if (AMalvinasHUD* HUD = PlayerController ? PlayerController->GetHUD<AMalvinasHUD>() : nullptr)
	{
		HUD->ClearSubtitle();
	}
}

void AMalvinasRadio::EndPlay(const EEndPlayReason::Type EndPlayReason)
{
	if (bIsOn)
	{
		TurnOff();
	}
	Super::EndPlay(EndPlayReason);
}

#undef LOCTEXT_NAMESPACE
