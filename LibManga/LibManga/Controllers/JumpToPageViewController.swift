import UIKit

@MainActor
protocol JumpToPageDelegate: AnyObject {
    func jumpToPage(didSelectPage page: Int)
}
class JumpToPageViewController: UIViewController,
    UIPickerViewDataSource, UIPickerViewDelegate {
    @IBOutlet private weak var pagePicker: UIPickerView!
    @IBOutlet private weak var subtitleLabel: UILabel!
    weak var delegate: JumpToPageDelegate?
    var pageCount = 0
    var currentPage = 1
    var chapterTitle = "Chapter 1"
    override func viewDidLoad() {
        super.viewDidLoad()
        subtitleLabel.text = "\(chapterTitle) · \(pageCount) pages"
        pagePicker.dataSource = self
        pagePicker.delegate = self
        if pageCount > 0 {
            let page = min(max(currentPage, 1), pageCount)
            pagePicker.selectRow(page - 1, inComponent: 0, animated: false)
        }
    }
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }
    func pickerView(_ pickerView: UIPickerView,
                    numberOfRowsInComponent component: Int) -> Int {
        return pageCount
    }
    func pickerView(_ pickerView: UIPickerView,
                    titleForRow row: Int,
                    forComponent component: Int) -> String? {
        return String(row + 1)
    }
    @IBAction private func goToPageTapped(_ sender: UIButton) {
        guard pageCount > 0 else { return }
        let row = pagePicker.selectedRow(inComponent: 0)
        guard (0..<pageCount).contains(row) else { return }
        delegate?.jumpToPage(didSelectPage: row + 1)
        dismiss(animated: true)
    }
}
