import SwiftUI

struct PhoneChangeSheet: View {
    private enum CodePhase: Equatable {
        case idle
        case sending
        case sent
        case verifying
        case failed
    }

    private enum Field: Hashable {
        case phone
        case code
        case password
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
    @State private var completedPhone = ""
    @State private var changeRequestId = UUID().uuidString
    @FocusState private var focus: Field?

    private var phoneOK: Bool {
        phone.range(of: "^1[3-9]\\d{9}$",
                   options: .regularExpression) != nil
    }

    private var canSubmit: Bool {
        phoneOK && code.count >= 4 && !busy
    }

    private var currentPhone: String {
        let value = (app.me?.phone ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? Tr("未绑定") : maskPhone(value)
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("更换手机号"), back: { dismiss() })
            if completedPhone.isEmpty {
                form
            } else {
                successState
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onChange(of: phone) { _ in
            if phase != .sending {
                phase = .idle
                note = ""
                devCode = ""
            }
            changeRequestId = UUID().uuidString
        }
    }

    private var form: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "iphone.gen3")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(OrbitTheme.jade)
                        .frame(width: 32, height: 32)
                        .background(OrbitTheme.jadeSoft,
                                    in: RoundedRectangle(cornerRadius: 9,
                                                         style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("当前手机号"))
                            .font(.system(size: 15))
                        Text(currentPhone)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(OrbitTheme.jade)
                }
                .padding(.vertical, 3)
            }

            Section {
                HStack(spacing: 10) {
                    TextField(Tr("新手机号"), text: $phone)
                        .keyboardType(.numberPad)
                        .textContentType(.telephoneNumber)
                        .focused($focus, equals: .phone)
                        .submitLabel(.next)
                    if phoneOK {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(OrbitTheme.jade)
                            .transition(.opacity.combined(with: .scale))
                    }
                }

                HStack(spacing: 10) {
                    TextField(Tr("短信验证码"), text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($focus, equals: .code)
                        .submitLabel(.next)
                    Button {
                        sendCode()
                    } label: {
                        if phase == .sending {
                            ProgressView()
                                .controlSize(.small)
                                .frame(width: 92)
                        } else {
                            Text(phase == .sent
                                 ? Tr("重新获取") : Tr("获取验证码"))
                                .font(.system(size: 13, weight: .medium))
                                .frame(minWidth: 76)
                        }
                    }
                    .buttonStyle(.borderless)
                    .disabled(!phoneOK || busy)
                }

                if !devCode.isEmpty {
                    Label(devCode, systemImage: "number.square.fill")
                        .font(.system(size: 13, weight: .medium,
                                      design: .monospaced))
                        .foregroundStyle(OrbitTheme.jade)
                } else if !note.isEmpty {
                    Label(note, systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(Tr("新手机号"))
            }

            Section {
                SecureField(Tr("当前登录密码"), text: $password)
                    .textContentType(.password)
                    .focused($focus, equals: .password)
                    .submitLabel(.done)
            } header: {
                Text(Tr("账户验证"))
            }

            if !error.isEmpty {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    submit()
                } label: {
                    HStack {
                        Spacer()
                        if phase == .verifying {
                            ProgressView()
                                .tint(.white)
                            Text(Tr("正在更换…"))
                        } else {
                            Text(Tr("更换手机号"))
                        }
                        Spacer()
                    }
                    .font(.system(size: 17, weight: .semibold))
                    .frame(height: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(OrbitTheme.jade)
                .disabled(!canSubmit)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(C.pageBg)
        .task {
            await Task.yield()
            focus = .phone
        }
    }

    private var successState: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 50)
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(OrbitTheme.jade)
                .symbolRenderingMode(.hierarchical)
            VStack(spacing: 7) {
                Text(Tr("手机号已更换"))
                    .font(.system(size: 23, weight: .bold))
                Text(completedPhone)
                    .font(.system(size: 15, weight: .medium,
                                  design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            Button {
                dismiss()
            } label: {
                Text(Tr("完成"))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(.borderedProminent)
            .tint(OrbitTheme.jade)
            .padding(.horizontal, 28)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.pageBg)
    }

    private func sendCode() {
        guard phase != .sending, !busy, phoneOK else { return }
        busy = true
        error = ""
        note = ""
        devCode = ""
        phase = .sending
        Task {
            do {
                let dev = try await API.shared.phoneChangeCode(phone: phone)
                devCode = dev ?? ""
                note = devCode.isEmpty ? Tr("验证码已发送") : ""
                phase = .sent
                focus = .code
            } catch {
                self.error = (error as? APIError)?.errorDescription
                    ?? Tr("发送失败")
                phase = .failed
            }
            busy = false
        }
    }

    private func submit() {
        guard canSubmit else { return }
        busy = true
        error = ""
        note = ""
        phase = .verifying
        focus = nil
        Task {
            do {
                let masked = try await API.shared.changePhone(
                    phone: phone,
                    code: code,
                    password: password,
                    requestId: changeRequestId
                )
                let shown = masked.isEmpty ? maskPhone(phone) : masked
                if var me = app.me {
                    me.phone = shown
                    app.me = me
                }
                await app.refreshMyProfile()
                completedPhone = shown
                phase = .idle
            } catch {
                self.error = (error as? APIError)?.errorDescription
                    ?? Tr("更换失败")
                phase = .failed
            }
            busy = false
        }
    }
}
