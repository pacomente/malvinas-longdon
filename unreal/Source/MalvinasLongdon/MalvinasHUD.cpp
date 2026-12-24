#include "MalvinasHUD.h"

#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/Font.h"
#include "MalvinasCharacter.h"
#include "MalvinasInteractionComponent.h"

void AMalvinasHUD::ShowSubtitle(const FText& Text)
{
	Subtitle = Text;
}

void AMalvinasHUD::ClearSubtitle()
{
	Subtitle = FText::GetEmpty();
}

void AMalvinasHUD::DrawHUD()
{
	Super::DrawHUD();

	if (!Canvas || !GEngine)
	{
		return;
	}

	UFont* Font = GEngine->GetLargeFont();
	// Mismo tamaño relativo en cualquier resolución.
	const float Scale = Canvas->ClipY / 1080.f * 1.5f;

	DrawRect(FLinearColor(1.f, 1.f, 1.f, 0.6f), Canvas->ClipX * 0.5f - 2.f, Canvas->ClipY * 0.5f - 2.f, 4.f, 4.f);

	if (const AMalvinasCharacter* Character = Cast<AMalvinasCharacter>(GetOwningPawn()))
	{
		const FText Prompt = Character->GetInteraction()->GetFocusedText();
		if (!Prompt.IsEmpty())
		{
			DrawCenteredText(FString::Printf(TEXT("[E] %s"), *Prompt.ToString()), Canvas->ClipY * 0.62f, Font, Scale);
		}
	}

	if (!Subtitle.IsEmpty())
	{
		DrawCenteredText(Subtitle.ToString(), Canvas->ClipY * 0.92f, Font, Scale);
	}
}

TArray<FString> AMalvinasHUD::WrapText(const FString& Text, float MaxWidth, UFont* Font, float Scale) const
{
	TArray<FString> Words;
	Text.ParseIntoArrayWS(Words);

	TArray<FString> Lines;
	FString Line;
	for (const FString& Word : Words)
	{
		const FString Candidate = Line.IsEmpty() ? Word : Line + TEXT(" ") + Word;

		float Width = 0.f;
		float Height = 0.f;
		GetTextSize(Candidate, Width, Height, Font, Scale);

		if (Width > MaxWidth && !Line.IsEmpty())
		{
			Lines.Add(Line);
			Line = Word;
		}
		else
		{
			Line = Candidate;
		}
	}
	if (!Line.IsEmpty())
	{
		Lines.Add(Line);
	}
	return Lines;
}

void AMalvinasHUD::DrawCenteredText(const FString& Text, float BottomY, UFont* Font, float Scale)
{
	const TArray<FString> Lines = WrapText(Text, Canvas->ClipX * 0.6f, Font, Scale);
	if (Lines.Num() == 0)
	{
		return;
	}

	TArray<float> Widths;
	float MaxWidth = 0.f;
	float LineHeight = 0.f;
	for (const FString& Line : Lines)
	{
		float Width = 0.f;
		float Height = 0.f;
		GetTextSize(Line, Width, Height, Font, Scale);
		Widths.Add(Width);
		MaxWidth = FMath::Max(MaxWidth, Width);
		LineHeight = FMath::Max(LineHeight, Height);
	}

	const float Padding = 10.f * Scale;
	const float CenterX = Canvas->ClipX * 0.5f;
	const float TopY = BottomY - LineHeight * Lines.Num();

	DrawRect(FLinearColor(0.f, 0.f, 0.f, 0.6f), CenterX - MaxWidth * 0.5f - Padding, TopY - Padding,
		MaxWidth + Padding * 2.f, LineHeight * Lines.Num() + Padding * 2.f);

	for (int32 Index = 0; Index < Lines.Num(); ++Index)
	{
		DrawText(Lines[Index], FLinearColor::White, CenterX - Widths[Index] * 0.5f, TopY + LineHeight * Index, Font, Scale);
	}
}
