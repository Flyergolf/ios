import SwiftUI

struct MessageBubbleView: View {
    let message: Message
    let isCurrentUser: Bool

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        HStack {
            if isCurrentUser { Spacer(minLength: 60) }

            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.system(size: theme.typography.md))
                    .foregroundColor(isCurrentUser ? .white : theme.colors.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        isCurrentUser
                            ? theme.colors.primary
                            : theme.colors.surface
                    )
                    .cornerRadius(18)
                    .overlay(
                        !isCurrentUser
                            ? RoundedRectangle(cornerRadius: 18)
                                .stroke(theme.colors.border, lineWidth: 0.5)
                            : nil
                    )

                Text(DateFormatting.messageTime(from: message.createdAt))
                    .font(.system(size: 11))
                    .foregroundColor(theme.colors.textSecondary)
            }

            if !isCurrentUser { Spacer(minLength: 60) }
        }
    }
}
