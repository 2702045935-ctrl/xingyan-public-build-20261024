import SwiftUI
import UIKit

private struct OnboardingFeature: Identifiable {
    let id: String
    let symbol: String
    let title: String
    let detail: String

    static let all: [OnboardingFeature] = [
        .init(id: "chat", symbol: "bubble.left.and.bubble.right.fill",
              title: "聊天与通话", detail: "单聊、群聊、语音和视频通话"),
        .init(id: "discover", symbol: "safari.fill",
              title: "动态与服务", detail: "朋友圈、视频号、小程序和常用服务"),
        .init(id: "security", symbol: "lock.shield.fill",
              title: "账号与安全", detail: "登录设备、隐私权限和安全设置可随时管理")
    ]
}

private enum NewUserOnboardingPhase: Equatable {
    case needsAvatar
    case uploading
    case avatarReady(String)
    case review(String)
    case submitting(String)
    case completed

    var step: Int {
        switch self {
        case .review, .submitting, .completed: return 1
        default: return 0
        }
    }

    var avatarPath: String {
        switch self {
        case .avatarReady(let path), .review(let path), .submitting(let path):
            return path
        default:
            return ""
        }
    }

    var isUploading: Bool {
        if case .uploading = self { return true }
        return false
    }

    var isSubmitting: Bool {
        if case .submitting = self { return true }
        return false
    }

    var canContinue: Bool {
        switch self {
        case .avatarReady, .review: return true
        default: return false
        }
    }
}

struct NewUserOnboardingView: View {
    @EnvironmentObject private var app: AppState
    @State private var phase: NewUserOnboardingPhase = .needsAvatar
    @State private var avatar: UIImage?
    @State private var showPicker = false
    @State private var uploadGeneration = 0
    @State private var error = ""
    @State private var appeared = false

    private var onboardingGreen: Color { Color(hex: 0x06C755) }
    private var onboardingGreenDeep: Color { Color(hex: 0x04A847) }

    var body: some View {
        ZStack {
            onboardingBackground

            VStack(spacing: 0) {
                heading

                Group {
                    if phase.step == 0 {
                        avatarStep
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)))
                    } else {
                        welcomeStep
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomAction
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, max(16, L.safeBottom))
        }
        .sheet(isPresented: $showPicker) {
            NativeAvatarPicker { image in
                avatar = image
                uploadAvatar(image)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.45)) { appeared = true }
        }
    }

    private var onboardingBackground: some View {
        Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
    }

    private var heading: some View {
        HStack {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(onboardingGreen)
                }
                .frame(width: 30, height: 30)
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
                Text((Lang.isEnglish || Lang.isRussian) ? "Star chat" : "星言")
                    .font(pfStyled(size: 16, weight: .semibold))
                    .foregroundColor(C.label)
            }
            Spacer()
            HStack(spacing: 7) {
                ForEach(0..<2, id: \.self) { index in
                    Capsule()
                        .fill(index <= phase.step
                              ? Color(uiColor: .label)
                              : Color(uiColor: .tertiaryLabel).opacity(0.32))
                        .frame(width: index == phase.step ? 28 : 12, height: 5)
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: phase.step)
                }
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : -10)
    }

    private var avatarStep: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Text(Tr("完善个人资料"))
                    .font(pfStyled(size: 28, weight: .bold))
                    .foregroundColor(C.label)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 38)
                Text(Tr("设置一张清晰头像，方便联系人和群成员识别你。"))
                    .font(pfStyled(size: 14))
                    .foregroundColor(C.subLabel)
                    .lineSpacing(4)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 9)

                Button { showPicker = true } label: {
                    ZStack {
                        Circle()
                            .fill(Color(uiColor: .secondarySystemGroupedBackground))
                            .frame(width: 174, height: 174)
                            .overlay {
                                Circle()
                                    .stroke(C.hairline, lineWidth: 0.8)
                            }
                            .shadow(color: Color.black.opacity(0.045), radius: 14, y: 5)

                        if let avatar {
                            Image(uiImage: avatar)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 160, height: 160)
                                .clipShape(Circle())
                        } else {
                            Circle()
                                .fill(Color(uiColor: .tertiarySystemGroupedBackground))
                                .frame(width: 160, height: 160)
                            VStack(spacing: 9) {
                                Image(systemName: "person.crop.circle")
                                    .font(.system(size: 50, weight: .regular))
                                    .foregroundColor(C.subLabel.opacity(0.66))
                                if phase.isUploading {
                                    ProgressView().tint(onboardingGreen)
                                } else {
                                    Text(Tr("选择头像"))
                                        .font(pfStyled(size: 13, weight: .medium))
                                        .foregroundColor(onboardingGreen)
                                }
                            }
                        }

                        if !phase.isUploading {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(onboardingGreen)
                                .frame(width: 42, height: 42)
                                .background(
                                    Circle()
                                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                                )
                                .overlay {
                                    Circle().stroke(C.hairline, lineWidth: 0.7)
                                }
                                .shadow(color: Color.black.opacity(0.10), radius: 6, y: 2)
                                .offset(x: 58, y: 58)
                        }
                    }
                    .padding(.top, 36)
                }
                .buttonStyle(OnboardingPressStyle())
                .disabled(phase.isUploading || phase.isSubmitting)
                .accessibilityLabel(Tr("选择头像"))

                HStack(spacing: 6) {
                    Image(systemName: phase.avatarPath.isEmpty
                          ? "photo.on.rectangle"
                          : "checkmark.circle.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(avatarStatusText)
                        .font(pfStyled(size: 13, weight: .medium))
                }
                .foregroundColor(phase.avatarPath.isEmpty ? C.subLabel : onboardingGreen)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground),
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
                .padding(.top, 15)

                if !error.isEmpty {
                    Text(UiLanguageText(error))
                        .font(pfStyled(size: 13))
                        .foregroundColor(C.red)
                        .multilineTextAlignment(.center)
                        .padding(.top, 12)
                }

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(C.subLabel)
                        .frame(width: 20)
                    Text(Tr("建议使用本人照片或能代表你的头像，之后可在「我 → 个人资料」里随时更换。"))
                        .font(pfStyled(size: 12.5))
                        .foregroundColor(C.subLabel)
                        .lineSpacing(3.5)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(13)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(C.hairline.opacity(0.8), lineWidth: 0.6)
                }
                .padding(.top, 22)
                .padding(.bottom, 12)
            }
        }
    }

    private var welcomeStep: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack {
                    Circle()
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                    Circle()
                        .stroke(C.hairline, lineWidth: 0.7)
                    Image(systemName: "checkmark")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(onboardingGreen)
                }
                .frame(width: 58, height: 58)
                .frame(maxWidth: .infinity)
                .padding(.top, 22)

                Text(Tr("欢迎开始使用"))
                    .font(pfStyled(size: 28, weight: .bold))
                    .foregroundColor(C.label)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)
                Text(Tr("账号已经创建。下面是星言的主要功能，进入后可随时在「发现」和「我」中找到。"))
                    .font(pfStyled(size: 14))
                    .foregroundColor(C.subLabel)
                    .lineSpacing(4)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 9)

                VStack(spacing: 10) {
                    ForEach(OnboardingFeature.all) { feature in
                        featureCard(feature)
                    }
                }
                .padding(.top, 22)

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(onboardingGreen)
                        .padding(.top, 2)
                    Text(Tr("头像和资料之后可在「我 → 个人信息」中修改；登录设备与隐私权限在「我 → 设置」中管理。"))
                        .font(pfStyled(size: 12.5))
                        .foregroundColor(C.subLabel)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(C.hairline.opacity(0.82), lineWidth: 0.6)
                )
                .padding(.top, 18)
                .padding(.bottom, 18)
            }
        }
    }

    private func featureCard(_ feature: OnboardingFeature) -> some View {
        HStack(spacing: 13) {
            Image(systemName: feature.symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(onboardingGreen)
                .frame(width: 42, height: 42)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(uiColor: .tertiarySystemGroupedBackground))
                )
            VStack(alignment: .leading, spacing: 3) {
                Text(Tr(feature.title))
                    .font(pfStyled(size: 15.5, weight: .semibold))
                    .foregroundColor(C.label)
                Text(Tr(feature.detail))
                    .font(pfStyled(size: 12.5))
                    .foregroundColor(C.subLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 70)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(C.hairline.opacity(0.82), lineWidth: 0.6))
    }

    private var bottomAction: some View {
        VStack(spacing: 13) {
            if !error.isEmpty && phase.step == 1 {
                Text(UiLanguageText(error))
                    .font(pfStyled(size: 13))
                    .foregroundColor(C.red)
            }

            Button {
                advance()
            } label: {
                HStack(spacing: 8) {
                    if phase.isSubmitting {
                        ProgressView().tint(.white)
                    }
                    Text(primaryButtonTitle)
                        .font(pfStyled(size: 16, weight: .semibold))
                    if phase.step == 0 && !phase.isSubmitting {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LinearGradient(
                        colors: canContinue
                              ? [onboardingGreen, onboardingGreenDeep]
                              : [C.subLabel.opacity(0.28), C.subLabel.opacity(0.28)],
                        startPoint: .leading, endPoint: .trailing))
                )
                .shadow(color: canContinue ? onboardingGreen.opacity(0.12) : .clear,
                        radius: 8, y: 3)
            }
            .buttonStyle(OnboardingPressStyle())
            .disabled(phase.isUploading || phase.isSubmitting)

            if case .review = phase {
                Button {
                    error = ""
                    if case .review(let path) = phase {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) {
                            phase = .avatarReady(path)
                        }
                    }
                } label: {
                    Text(Tr("返回上一步"))
                        .font(pfStyled(size: 13))
                        .foregroundColor(C.subLabel)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 14)
    }

    private var canContinue: Bool {
        phase.canContinue
    }

    private var avatarStatusText: String {
        switch phase {
        case .uploading:
            return Tr("头像已保存在本机，可以继续")
        case .avatarReady, .review, .submitting:
            return Tr("头像已在本机就绪，可以立即继续")
        case .needsAvatar, .completed:
            return Tr("点击选择你的头像")
        }
    }

    private var primaryButtonTitle: String {
        switch phase {
        case .review:
            return Tr("完成，进入星言")
        case .submitting:
            return Tr("正在完成设置…")
        default:
            return Tr("继续")
        }
    }

    private func advance() {
        error = ""
        switch phase {
        case .needsAvatar:
            error = Tr("请先选择一张头像")
        case .uploading:
            error = Tr("头像正在上传，请稍候")
        case .avatarReady(let path):
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                phase = .review(path)
            }
        case .review(let path):
            finish(path: path)
        case .submitting, .completed:
            break
        }
    }

    private func uploadAvatar(_ image: UIImage) {
        uploadGeneration += 1
        let generation = uploadGeneration
        phase = .uploading
        error = ""
        let path = stageLocalAvatarPreview(image)
        app.markMyAvatarPending(path: path)
        guard uploadGeneration == generation else { return }
        phase = .avatarReady(path)
    }

    private func finish(path: String) {
        guard case .review = phase else { return }
        phase = .submitting(path)
        error = ""
        if path.hasPrefix("local-avatar-") {
            app.finishNewUserOnboardingLocally(localAvatarPath: path)
            SystemHaptics.success()
            phase = .completed
            return
        }
        Task {
            do {
                try await app.finishNewUserOnboarding(avatar: path, interests: [])
                await MainActor.run {
                    SystemHaptics.success()
                    phase = .completed
                }
            } catch {
                await MainActor.run {
                    phase = .review(path)
                    self.error = (error as? APIError)?.errorDescription ?? Tr("保存失败，请重试")
                }
            }
        }
    }
}

private struct OnboardingPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
