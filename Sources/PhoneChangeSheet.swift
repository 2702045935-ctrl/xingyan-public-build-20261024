import SwiftUI

struct PhoneChangeSheet: View {
    private enum CodePhase: Equatable {
        case idle
        case sending
        case sent
        case verifying
        case failed
    }

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var phone = ""
    @State private var code = ""
    @State private var password = ""
    @State private var busy = false
    @State private var error = ""
    @State private var note = ""
    @State private var devCode = ""
    @State private var phase: CodePhase = .idle
    @State private var changeRequestId = UUID().uuidString

    private var phoneOK: Bool {
        phone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil
    }

    var body: some View {

        VStack(spacing: 0) {
            NavBar(title: Tr("更换手机号"), back: { dismiss() })
            VStack(alignment: .leading, spacing: 14) {
                Text(Tr("新手机号要能收短信验证码；手机号一年只能换一次。"))
                    .font(pfStyled(size: 13)).foregroundColor(C.subLabel)

                HStack(spacing: 10) {
                    TextField(Tr("新手机号"), text: $phone).keyboardType(.numberPad)
                    Button(phase == .sending ? Tr("发送中…") : Tr("获取验证码")) { sendCode() }
                        .font(pfStyled(size: 14)).foregroundColor(C.loginGreen)
                        .disabled(!phoneOK || busy || phase == .sending)
                }
                .padding(.horizontal, 14).frame(height: 52)
                .background(C.cardBg)

                TextField(Tr("验证码"), text: $code).keyboardType(.numberPad)
                    .padding(.horizontal, 14).frame(height: 52)
                    .background(C.cardBg)

                if !devCode.isEmpty {
                    Text(Tr("本机直接显示验证码：") + devCode)
                        .font(pfStyled(size: 13)).foregroundColor(C.loginGreen)
                }

                SecureField(Tr("当前登录密码（没配短信通道时用）"), text: $password)
                    .padding(.horizontal, 14).frame(height: 52)
                    .background(C.cardBg)

                if !note.isEmpty { Text(note).font(pfStyled(size: 13)).foregroundColor(C.subLabel) }
                if !error.isEmpty { Text(error).font(pfStyled(size: 13)).foregroundColor(C.red) }

                Button { submit() } label: {
                    Text(phase == .verifying ? Tr("正在确认…") : Tr("确认更换"))
                        .font(pfStyled(size: 17, weight: .medium)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(phoneOK && !busy ? C.loginGreen : C.subLabel)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .disabled(busy || !phoneOK)

                Spacer(minLength: 0)
            }
            .padding(20)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
    }

    private func sendCode() {
        guard phase != .sending, !busy else { return }
        busy = true; error = ""; note = ""; devCode = ""
        phase = .sending
        Task {
            do {
                let dev = try await API.shared.phoneChangeCode(phone: phone)
                devCode = dev ?? ""
                note = devCode.isEmpty ? Tr("验证码已发送，5 分钟内有效") : Tr("没配短信通道，验证码直接显示在这里")
                phase = .sent
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "发送失败"
                phase = .failed
            }
            busy = false
        }
    }

    private func submit() {
        guard !busy else { return }
        busy = true; error = ""; note = ""
        phase = .verifying
        Task {
            do {
                let masked = try await API.shared.changePhone(
                    phone: phone,
                    code: code,
                    password: password,
                    requestId: changeRequestId
                )
                app.show(Tr("手机号已更换为 ") + (masked.isEmpty ? phone : masked))
                dismiss()
            } catch {
                self.error = (error as? APIError)?.errorDescription ?? "更换失败"
                phase = .failed
            }
            busy = false
        }
    }
}
