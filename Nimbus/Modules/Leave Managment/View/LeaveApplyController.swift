//
//  LeaveApplyController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/11/26.
//

import UIKit
import UniformTypeIdentifiers

class LeaveApplyController: UIViewController {
    
    // MARK: - Outlets
    
    @IBOutlet weak var lblLeaveAvailable: UILabel!
    @IBOutlet weak var viewLeave: UIView!
    @IBOutlet weak var txtFieldLeaveType: UITextField!
    @IBOutlet weak var txtFieldFormDate: UITextField!
    @IBOutlet weak var txtFieldToDate: UITextField!
    @IBOutlet weak var txtViewReason: UITextView!
    @IBOutlet weak var lblAttachmentName: UILabel!
    @IBOutlet weak var btnBrowse: UIButton!
    @IBOutlet weak var btnSubmit: UIButton!
    
    @IBOutlet weak var viewLeaveType: UIView!
    @IBOutlet weak var tblViewLeaveType: UITableView!
    
    
    // MARK: - Properties
    
    private var viewModel: LeaveApplyViewModelProtocol = LeaveApplyViewModel()
    
    private let leaveTypes = ["Casual Leave", "Short Leave", "Earned Leave"]
    private weak var leaveTypeChevronLabel: UILabel?
    
    private var selectedFromDate: Date?
    private var selectedToDate: Date?
    private var selectedFileBase64: String?
    
    private let placeholderReason = "Enter reason for leave..."
    
    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupLeaveTypeDropdown()
        setupTextView()
        setupTapToDismissKeyboard()
        setupKeyboardObservers()
        bindViewModel()
    }
    
    // MARK: - Configuration
    
    func configure(viewModel: LeaveApplyViewModelProtocol) {
        self.viewModel = viewModel
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        lblLeaveAvailable.layer.cornerRadius = lblLeaveAvailable.bounds.height / 2
        btnSubmit.layer.cornerRadius = btnSubmit.bounds.height / 2
        if let btnBrowse = btnBrowse {
            btnBrowse.layer.cornerRadius = btnBrowse.bounds.height / 2
        }
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        // 1. Available CL Badge
        lblLeaveAvailable.text = "Available CL: 1.5"
        lblLeaveAvailable.textColor = AppColors.royalBlue
        lblLeaveAvailable.backgroundColor = UIColor(hex: "#EEF2FF")
        lblLeaveAvailable.font = AppFonts.custom(.semiBold, size: 12)
        lblLeaveAvailable.textAlignment = .center
        lblLeaveAvailable.layer.cornerRadius = 13
        lblLeaveAvailable.clipsToBounds = true
        
        // 2. Main Card Container
        viewLeave.layer.cornerRadius = 20
        viewLeave.layer.masksToBounds = true
        viewLeave.layer.borderWidth = 1
        viewLeave.layer.borderColor = AppColors.border.cgColor
        
        // 3. Text Fields Styling
        styleTextField(txtFieldLeaveType)
        styleTextField(txtFieldFormDate)
        styleTextField(txtFieldToDate)
        
        txtFieldLeaveType.text = leaveTypes.first ?? "Casual Leave"
        txtFieldLeaveType.delegate = self
        txtFieldLeaveType.tintColor = .clear
        setupLeaveTypeChevron()
        
        txtFieldFormDate.placeholder = "Select date"
        txtFieldToDate.placeholder = "Select date"
        setupDateFieldsIcons()
        
        // 4. Text View Styling
        txtViewReason.layer.cornerRadius = 12
        txtViewReason.layer.borderWidth = 1
        txtViewReason.layer.borderColor = AppColors.border.cgColor
        txtViewReason.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        txtViewReason.font = AppFonts.custom(.regular, size: 14)
        
        // 5. Browse Button
        if let btnBrowse = btnBrowse {
            btnBrowse.backgroundColor = UIColor(hex: "#EEF2FF")
            btnBrowse.setTitleColor(AppColors.royalBlue, for: .normal)
            btnBrowse.titleLabel?.font = AppFonts.custom(.semiBold, size: 13)
            btnBrowse.layer.cornerRadius = 14
            btnBrowse.clipsToBounds = true
        }
        
        // 6. Submit Button
        btnSubmit.setTitle("Submit request", for: .normal)
        btnSubmit.setTitleColor(.white, for: .normal)
        btnSubmit.titleLabel?.font = AppFonts.custom(.bold, size: 16)
        btnSubmit.backgroundColor = AppColors.royalBlue
        btnSubmit.layer.cornerRadius = 26
        btnSubmit.clipsToBounds = true
    }
    
    private func styleTextField(_ textField: UITextField) {
        textField.layer.cornerRadius = 12
        textField.layer.borderWidth = 1
        textField.layer.borderColor = AppColors.border.cgColor
        textField.textColor = AppColors.textPrimary
        textField.font = AppFonts.custom(.medium, size: 14)
        
        // Left padding view
        let leftPaddingView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: textField.frame.height))
        textField.leftView = leftPaddingView
        textField.leftViewMode = .always
    }
    
    private func setupLeaveTypeChevron() {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 34, height: 24))
        container.isUserInteractionEnabled = false
        
        let chevronLabel = UILabel(frame: CGRect(x: 0, y: 0, width: 22, height: 20))
        chevronLabel.text = "⌄"
        chevronLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        chevronLabel.textColor = AppColors.textSecondary
        chevronLabel.textAlignment = .center
        
        container.addSubview(chevronLabel)
        leaveTypeChevronLabel = chevronLabel
        txtFieldLeaveType.rightView = container
        txtFieldLeaveType.rightViewMode = .always
    }
    
    private func setupLeaveTypeDropdown() {
        viewLeaveType.isHidden = true
        viewLeaveType.layer.cornerRadius = 12
        viewLeaveType.layer.borderWidth = 1
        viewLeaveType.layer.borderColor = AppColors.border.cgColor
        viewLeaveType.layer.shadowColor = UIColor.black.cgColor
        viewLeaveType.layer.shadowOpacity = 0.08
        viewLeaveType.layer.shadowOffset = CGSize(width: 0, height: 4)
        viewLeaveType.layer.shadowRadius = 8
        viewLeaveType.clipsToBounds = false
        
        tblViewLeaveType.delegate = self
        tblViewLeaveType.dataSource = self
        tblViewLeaveType.layer.cornerRadius = 12
        tblViewLeaveType.clipsToBounds = true
        tblViewLeaveType.backgroundColor = .clear
        tblViewLeaveType.separatorColor = AppColors.border
        tblViewLeaveType.separatorInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        tblViewLeaveType.rowHeight = 40
        tblViewLeaveType.isScrollEnabled = false
        tblViewLeaveType.tableFooterView = UIView()
        
        view.bringSubviewToFront(viewLeaveType)
    }
    
    private func toggleLeaveTypeDropdown() {
        if viewLeaveType.isHidden {
            showLeaveTypeDropdown()
        } else {
            hideLeaveTypeDropdown()
        }
    }
    
    private func showLeaveTypeDropdown() {
        view.endEditing(true)
        view.bringSubviewToFront(viewLeaveType)
        tblViewLeaveType.reloadData()
        viewLeaveType.isHidden = false
        UIView.animate(withDuration: 0.2) {
            self.leaveTypeChevronLabel?.transform = CGAffineTransform(rotationAngle: .pi)
        }
    }
    
    private func hideLeaveTypeDropdown() {
        guard viewLeaveType != nil, !viewLeaveType.isHidden else { return }
        viewLeaveType.isHidden = true
        UIView.animate(withDuration: 0.2) {
            self.leaveTypeChevronLabel?.transform = .identity
        }
    }
    
    private func setupDateFieldsIcons() {
        setupDateFieldIcon(for: txtFieldFormDate, action: #selector(didTapFromDateField))
        setupDateFieldIcon(for: txtFieldToDate, action: #selector(didTapToDateField))
        
        txtFieldFormDate.delegate = self
        txtFieldToDate.delegate = self
    }
    
    private func setupDateFieldIcon(for textField: UITextField, action: Selector) {
        let button = UIButton(type: .system)
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            button.setImage(UIImage(systemName: "calendar", withConfiguration: config), for: .normal)
        } else {
            button.setTitle("📅", for: .normal)
        }
        button.tintColor = AppColors.royalBlue
        button.frame = CGRect(x: 0, y: 0, width: 34, height: 24)
        button.addTarget(self, action: action, for: .touchUpInside)
        
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 24))
        button.center = CGPoint(x: 17, y: 12)
        container.addSubview(button)
        
        textField.rightView = container
        textField.rightViewMode = .always
    }
    
    @objc private func didTapFromDateField() {
        openCalendarPicker(isFromDate: true)
    }
    
    @objc private func didTapToDateField() {
        openCalendarPicker(isFromDate: false)
    }
    
    private func openCalendarPicker(isFromDate: Bool) {
        view.endEditing(true)
        let initialDate = isFromDate ? (selectedFromDate ?? Date()) : (selectedToDate ?? (selectedFromDate ?? Date()))
        let minDate = isFromDate ? nil : selectedFromDate
        
        CommonCalendarPickerController.present(
            from: self,
            title: "",
            initialDate: initialDate,
            minDate: minDate
        ) { [weak self] date in
            guard let self = self else { return }
            if isFromDate {
                self.selectedFromDate = date
                self.txtFieldFormDate.text = self.dateFormatter.string(from: date)
                if let to = self.selectedToDate, to < date {
                    self.selectedToDate = date
                    self.txtFieldToDate.text = self.dateFormatter.string(from: date)
                }
            } else {
                self.selectedToDate = date
                self.txtFieldToDate.text = self.dateFormatter.string(from: date)
            }
        }
    }
    
  
    
    // MARK: - Reason TextView Placeholder Handling
    
    private func setupTextView() {
        txtViewReason.delegate = self
        txtViewReason.text = placeholderReason
        txtViewReason.textColor = AppColors.textPlaceholder
    }
    
    // MARK: - Keyboard Handling
    
    private func setupTapToDismissKeyboard() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc internal override func dismissKeyboard() {
        view.endEditing(true)
        hideLeaveTypeDropdown()
    }
    
    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(self,selector: #selector(keyboardWillShow(_:)),name: UIResponder.keyboardWillShowNotification,object: nil)
        NotificationCenter.default.addObserver(self,selector: #selector(keyboardWillHide(_:)),name: UIResponder.keyboardWillHideNotification,object: nil)
    }
    
    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else {return}
        
        if txtViewReason.isFirstResponder {
            let offset = min(keyboardFrame.height - 40, 150)
            UIView.animate(withDuration: duration) {
                self.view.transform = CGAffineTransform(translationX: 0, y: -offset)
            }
        }
    }
    
    @objc private func keyboardWillHide(_ notification: Notification) {
        guard let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else {return}
        UIView.animate(withDuration: duration) {
            self.view.transform = .identity
        }
    }
    
    // MARK: - ViewModel Binding
    
    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.btnSubmit.isEnabled = !isLoading
            self.btnSubmit.alpha = isLoading ? 0.6 : 1.0
            self.btnBrowse?.isEnabled = !isLoading
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }
        
        viewModel.onApplySuccess = { [weak self] message, totalLeaveDays in
            guard let self = self else { return }
            self.handleLeaveAppliedSuccess(message: message, totalLeaveDays: totalLeaveDays)
        }
        
        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
    }
    
    private func handleLeaveAppliedSuccess(message: String, totalLeaveDays: Int) {
        let leaveType = txtFieldLeaveType.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fromDate = txtFieldFormDate.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let toDate = txtFieldToDate.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        showAlert(title: "Leave Request Submitted", message: message) { [weak self] in
            guard let self = self else { return }
            
            let durationText: String
            if totalLeaveDays <= 1 || fromDate == toDate {
                durationText = "\(fromDate) · 1 day"
            } else {
                durationText = "\(fromDate) – \(toDate) · \(totalLeaveDays) days"
            }
            
            self.resetFormFields()
            
            // If embedded inside LeaveBalanceController, push to history & switch to History tab (index 2)
            if let balanceParent = self.parent as? LeaveBalanceController {
                balanceParent.addNewLeaveToHistory(leaveType: leaveType, durationText: durationText)
                balanceParent.switchToTab(index: 2)
            } else if let nav = self.navigationController, nav.viewControllers.first != self {
                nav.popViewController(animated: true)
            }
        }
    }
    
    private func resetFormFields() {
        selectedFromDate = nil
        selectedToDate = nil
        selectedFileBase64 = nil
        txtFieldFormDate.text = ""
        txtFieldToDate.text = ""
        txtViewReason.text = placeholderReason
        txtViewReason.textColor = AppColors.textPlaceholder
        lblAttachmentName?.text = "Upload PDF, JPG or PNG"
        lblAttachmentName?.textColor = AppColors.textSecondary
    }
    
    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }
    
    // MARK: - Actions
    
    @IBAction func btnBrowseTapped(_ sender: Any) {
        hideLeaveTypeDropdown()
        let documentPicker: UIDocumentPickerViewController
        if #available(iOS 14.0, *) {
            let supportedTypes: [UTType] = [.pdf, .png, .jpeg, .image]
            documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: supportedTypes, asCopy: true)
        } else {
            documentPicker = UIDocumentPickerViewController(documentTypes: ["public.image", "com.adobe.pdf"], in: .import)
        }
        documentPicker.delegate = self
        documentPicker.allowsMultipleSelection = false
        present(documentPicker, animated: true)
    }
    
    @IBAction func btnSubmitLeave(_ sender: Any) {
        view.endEditing(true)
        hideLeaveTypeDropdown()
        
        let leaveType = txtFieldLeaveType.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let reason = (txtViewReason.text == placeholderReason)
            ? ""
            : (txtViewReason.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        
        viewModel.applyLeave(
            leaveType: leaveType,
            startDate: selectedFromDate,
            endDate: selectedToDate,
            reason: reason,
            fileBase64: selectedFileBase64
        )
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension LeaveApplyController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return leaveTypes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "LeaveTypeTableViewCell",for: indexPath) as? LeaveTypeTableViewCell else {return UITableViewCell()}
        
        let leaveType = leaveTypes[indexPath.row]
        let isSelected = (leaveType == txtFieldLeaveType.text)
        cell.configure(title: leaveType, isSelected: isSelected)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        txtFieldLeaveType.text = leaveTypes[indexPath.row]
        hideLeaveTypeDropdown()
    }
}

// MARK: - UITextViewDelegate

extension LeaveApplyController: UITextViewDelegate {
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        hideLeaveTypeDropdown()
        if textView.text == placeholderReason {
            textView.text = ""
            textView.textColor = AppColors.textPrimary
        }

    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = placeholderReason
            textView.textColor = AppColors.textPlaceholder
        }
    }

}

// MARK: - UIDocumentPickerDelegate

extension LeaveApplyController: UIDocumentPickerDelegate {
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let selectedUrl = urls.first else { return }
        let fileName = selectedUrl.lastPathComponent
        
        FileBase64Helper.base64StringAsync(from: selectedUrl) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let base64String):
                self.selectedFileBase64 = base64String
                self.lblAttachmentName?.text = fileName
                self.lblAttachmentName?.textColor = AppColors.royalBlue
                
            case .failure(let error):
                self.selectedFileBase64 = nil
                self.lblAttachmentName?.text = "Upload PDF, JPG or PNG"
                self.lblAttachmentName?.textColor = AppColors.textSecondary
                self.showAlert(title: "Attachment Error", message: error.localizedDescription)
            }
        }
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        // User cancelled, keep existing attachment or text
    }
}

// MARK: - UITextFieldDelegate

extension LeaveApplyController: UITextFieldDelegate {
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if textField == txtFieldLeaveType {
            toggleLeaveTypeDropdown()
            return false
        } else if textField == txtFieldFormDate {
            hideLeaveTypeDropdown()
            openCalendarPicker(isFromDate: true)
            return false
        } else if textField == txtFieldToDate {
            hideLeaveTypeDropdown()
            openCalendarPicker(isFromDate: false)
            return false
        }
        return true
    }
}

// MARK: - UIGestureRecognizerDelegate

extension LeaveApplyController: UIGestureRecognizerDelegate {
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if let touchedView = touch.view,
           touchedView.isDescendant(of: viewLeaveType) || touchedView.isDescendant(of: txtFieldLeaveType) {
            return false
        }
        return true
    }
}
