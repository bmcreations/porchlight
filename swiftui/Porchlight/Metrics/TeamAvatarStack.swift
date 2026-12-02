import SwiftUI

/// Overlapping avatars with a "+N" chip when there are more than fit.
struct TeamAvatarStack: View {
    let members: [TeamMember]
    var maxVisible: Int = 5
    var size: CGFloat = 32

    var body: some View {
        HStack(spacing: -size * 0.3) {
            ForEach(members.prefix(maxVisible)) { member in
                MemberAvatar(member: member, size: size)
                    .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 2))
            }
            if members.count > maxVisible {
                Text("+\(members.count - maxVisible)")
                    .font(.caption2.weight(.bold))
                    .frame(width: size, height: size)
                    .background(Color.primary.opacity(0.1), in: Circle())
                    .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 2))
            }
        }
    }
}

struct MemberAvatar: View {
    let member: TeamMember
    var size: CGFloat = 36

    var body: some View {
        Circle()
            .fill(Color.avatar(hue: member.hue).gradient)
            .frame(width: size, height: size)
            .overlay {
                Text(member.initials)
                    .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .overlay(alignment: .bottomTrailing) {
                if member.online {
                    Circle()
                        .fill(Color.green)
                        .frame(width: size * 0.28, height: size * 0.28)
                        .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 1.5))
                }
            }
    }
}

/// A member row: avatar, name, role and a status capsule.
struct TeamMemberRow: View {
    let member: TeamMember

    var body: some View {
        HStack(spacing: 12) {
            MemberAvatar(member: member)
            VStack(alignment: .leading, spacing: 2) {
                Text(member.name)
                    .font(.subheadline.weight(.medium))
                Text(member.role)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(member.online ? "Online" : "Away")
                .pill(member.online ? .green : .gray)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
