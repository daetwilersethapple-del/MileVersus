import SwiftUI

struct AppearancePicker: View {
    @Binding var appearance: PaceAppearance
    @Environment(\.colorScheme) private var colorScheme
    private var palette: PaceAppearance { appearance.resolved(for: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Label(Copy.appearance.text, systemImage: "paintpalette")
                .font(appearance.type(.heading))
            Text(Copy.appearanceExplanation.text)
                .font(appearance.type(.detail))
                .foregroundStyle(palette.secondaryColor)

            Picker(Copy.theme.text, selection: $appearance.theme) {
                ForEach(PaceTheme.allCases) { theme in
                    Text(theme.name.text).tag(theme)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("appearance.theme")

            VStack(alignment: .leading, spacing: 10) {
                Text(Copy.font.text).font(appearance.type(.heading))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], spacing: 10) {
                    ForEach(PaceFont.allCases) { font in
                        option(name: font.name.text, selected: appearance.font == font) {
                            appearance.font = font
                        } label: {
                            Text(font.name.text)
                                .font(PaceTypography.font(.button, family: font))
                        }
                    }
                }
            }

            colorChoices(title: .background, options: PaceBackground.allCases,
                         selection: $appearance.background, name: { palette.isLight ? $0.lightName : $0.name }, color: { palette.isLight ? $0.lightPaletteColor.color : $0.paletteColor.color })
            colorChoices(title: .highlight, options: PaceHighlight.allCases,
                         selection: $appearance.highlight, name: { $0.name }, color: { palette.isLight ? $0.lightPaletteColor.color : $0.paletteColor.color })

            Text(Copy.paletteExplanation.text)
                .font(appearance.type(.caption))
                .foregroundStyle(palette.secondaryColor)
            Button(Copy.resetAppearance.text) { appearance = .standard }
                .font(appearance.type(.button))
                .foregroundStyle(palette.highlightColor)
                .frame(minHeight: 44)
        }
        .padding(20)
        .background(palette.surfaceColor, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(palette.primaryColor.opacity(0.09)))
    }

    private func colorChoices<Option: Identifiable & Equatable>(
        title: Copy, options: [Option], selection: Binding<Option>,
        name: @escaping (Option) -> Copy, color: @escaping (Option) -> Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.text).font(appearance.type(.heading))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 10) {
                ForEach(options) { item in
                    option(name: name(item).text, selected: selection.wrappedValue == item) {
                        selection.wrappedValue = item
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(color(item))
                                .overlay(Circle().strokeBorder(palette.secondaryColor, lineWidth: 1))
                                .frame(width: 22, height: 22)
                                .accessibilityHidden(true)
                            Text(name(item).text).font(appearance.type(.detail))
                        }
                    }
                }
            }
        }
    }

    private func option<Label: View>(
        name: String, selected: Bool, action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                label()
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(palette.highlightColor)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(palette.primaryColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 48)
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(selected ? palette.highlightColor : palette.secondaryColor.opacity(0.4), lineWidth: selected ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
