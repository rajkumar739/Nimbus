//
//  LoginController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 05/12/26.
//

import UIKit

class LoginController: UIViewController {

    @IBOutlet weak var txtFieldUserID: UITextField!
    @IBOutlet weak var txtFieldPassword: UITextField!
    @IBOutlet weak var btnRemmber: UIButton!
    @IBOutlet weak var btnForgot: UIButton!
    @IBOutlet weak var btnLogin: UIButton!

    // MARK: - Properties
    
    private let viewModel: LoginViewModelProtocol = LoginViewModel()
    private weak var passwordToggleButton: UIButton?
    private var loadingHUD: LoadingView?
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        bindViewModel()
        loadRememberedCredentials()
        hideKeyboardWhenTappedAround()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        btnLogin.setCornerRadius(12)
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        txtFieldUserID.borderStyle = .none
        txtFieldUserID.applyNimbusInputStyle(placeholder: "EMP-1042", leftPadding: 14)
        txtFieldUserID.returnKeyType = .next
        txtFieldUserID.autocorrectionType = .no
        txtFieldUserID.delegate = self
        
        txtFieldPassword.borderStyle = .none
        txtFieldPassword.applyNimbusInputStyle(placeholder: "Enter your password", leftPadding: 14)
        txtFieldPassword.isSecureTextEntry = true
        txtFieldPassword.returnKeyType = .done
        txtFieldPassword.delegate = self
        setupPasswordToggle()
        
        btnForgot.setTitleColor(AppColors.royalBlue, for: .normal)
        updateRememberMeUI()
        btnRemmber.setCornerRadius(4)

    }
    
    private func setupPasswordToggle() {
        let button = UIButton(type: .system)
        button.setTitle("Show", for: .normal)
        button.setTitleColor(AppColors.royalBlue, for: .normal)
        button.titleLabel?.font = AppFonts.buttonSmall
        button.frame = CGRect(x: 0, y: 0, width: 56, height: 32)
        button.addTarget(self, action: #selector(togglePasswordVisibility), for: .touchUpInside)
        
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 64, height: 32))
        button.center = CGPoint(x: 28, y: 16)
        container.addSubview(button)
        
        passwordToggleButton = button
        txtFieldPassword.rightView = container
        txtFieldPassword.rightViewMode = .always
    }
    
    private func updateRememberMeUI() {
        if viewModel.isRememberMeSelected {
            btnRemmber.setImage(UIImage(named: "check_icon"), for: .normal)
            btnRemmber.setBorder(width: 0, color: .clear)
            btnRemmber.backgroundColor = AppColors.royalBlue
        } else {
            btnRemmber.setImage(nil, for: .normal)
            btnRemmber.setCornerRadius(4)
            btnRemmber.setBorder(width: 1.5, color: AppColors.border)
            btnRemmber.backgroundColor = .black

        }
    }
    
    private func loadRememberedCredentials() {
        if let savedID = viewModel.loadRememberedUserID() {
            txtFieldUserID.text = savedID
        }
        if let savedPassword = viewModel.loadRememberedPassword() {
            txtFieldPassword.text = savedPassword
        }
    }
    
    // MARK: - ViewModel Binding
    
    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.btnLogin.isEnabled = !isLoading
            if isLoading {
                self.showLoading(message: "Signing in...")
            } else {
                self.hideLoading()
            }
        }
        
        viewModel.onRememberMeChanged = { [weak self] _ in
            self?.updateRememberMeUI()
        }
        
        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
        
        viewModel.onLoginSuccess = { [weak self] response in
            self?.navigateToCompanyList(with: response)
        }
    }
    
    private func navigateToCompanyList(with response: LoginResponse) {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let companyListVC = targetStoryboard.instantiateViewController(
            withIdentifier: "CompanyListController"
        ) as? CompanyListController else {
            return
        }

        companyListVC.configure(with: response)

        if let navigationController = navigationController {
            navigationController.pushViewController(companyListVC, animated: true)
        } else {
            companyListVC.modalPresentationStyle = .fullScreen
            present(companyListVC, animated: true)
        }
    }
    
    private func showLoading(message: String) {
        if loadingHUD == nil {
            let hud = LoadingView(message: message)
            view.addSubview(hud)
            hud.pinToEdges(of: view)
            hud.start()
            loadingHUD = hud
        }
    }
    
    private func hideLoading() {
        loadingHUD?.stop()
        loadingHUD = nil
    }
    
    // MARK: - Actions
    
    @objc private func togglePasswordVisibility() {
        txtFieldPassword.isSecureTextEntry.toggle()
        let title = txtFieldPassword.isSecureTextEntry ? "Show" : "Hide"
        passwordToggleButton?.setTitle(title, for: .normal)
    }

    @IBAction func btnLoginAction(_ sender: Any) {
        view.endEditing(true)
        viewModel.login(
            userID: txtFieldUserID.text ?? "",
            password: txtFieldPassword.text ?? ""
        )
    }
    
    @IBAction func btnForgotAction(_ sender: Any) {
        showAlert(title: "Forgot Password",message: "Please contact your HR administrator to reset your password.")
    }
    
    @IBAction func btnRemenberAction(_ sender: Any) {
        viewModel.toggleRememberMe()
    }
}

// MARK: - UITextFieldDelegate

extension LoginController: UITextFieldDelegate {
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == txtFieldUserID {
            txtFieldPassword.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}
