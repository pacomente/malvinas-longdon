#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "MalvinasHUD.generated.h"

class UFont;

/** Dibuja el punto central, el cartel "[E] ..." y los subtítulos. */
UCLASS()
class MALVINASLONGDON_API AMalvinasHUD : public AHUD
{
	GENERATED_BODY()

public:
	virtual void DrawHUD() override;

	/** Muestra un subtítulo hasta que se cambie o se borre. */
	void ShowSubtitle(const FText& Text);
	void ClearSubtitle();

private:
	/** Dibuja texto centrado sobre un fondo oscuro. BottomY es el borde de abajo. */
	void DrawCenteredText(const FString& Text, float BottomY, UFont* Font, float Scale);

	/** Corta el texto en renglones que entren en MaxWidth. */
	TArray<FString> WrapText(const FString& Text, float MaxWidth, UFont* Font, float Scale) const;

	FText Subtitle;
};
