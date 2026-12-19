import UIKit
import Toast
class DiscoverViewController: UIViewController {
    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var collectionView: UICollectionView!
    private let api:MangaAPI = MangaAPI()
    private var mangaList: [Manga] = []
    private var isLoading: Bool = false
    private var morePages:Bool = true
    private var currentSearch = ""
    private var loadingTask: Task<Void, Never>?
    private func loadManga() {
        guard !isLoading,morePages else { return }
        isLoading=true
        view.makeToastActivity(.center)
        loadingTask = Task {
            defer {
                if !Task.isCancelled{
                    isLoading = false
                    view.hideToastActivity()
                }
            }
            do {
                let mangas = try await api.fetchManga(limit: 20, offset: mangaList.count, search: currentSearch, language: "en")
                guard !Task.isCancelled else { return }
                self.mangaList.append(contentsOf: mangas.data)
                morePages = mangaList.count < mangas.total && !mangas.data.isEmpty
                collectionView.reloadData()
                if mangaList.isEmpty {
                    view.makeToast(
                        "No manga found",
                        duration: 2.0,
                        position: .center
                    )
                }
            }catch{
                guard !Task.isCancelled else { return }
                view.makeToast(
                        "Failed to load manga. Check your connection.",
                        duration: 3.0,
                        position: .center
                    )
                print("Shit happen MamaVerga", error)
            }
        }
    }
    private func startSearch(query: String) {
        loadingTask?.cancel()
        loadingTask = nil
        isLoading = false
        currentSearch = query
        mangaList.removeAll()
        morePages = true
        collectionView.reloadData()
        collectionView.setContentOffset(
            CGPoint(x: 0, y: -collectionView.adjustedContentInset.top),
            animated: false
        )
        loadManga()
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.dataSource = self
        collectionView.delegate = self
        searchBar.delegate = self
        loadManga()
        
        // Do any additional setup after loading the view.
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        super.prepare(for: segue, sender: sender)
        guard segue.identifier == "showMangaDetails" else {
            return
        }
        guard let destination = segue.destination as? MangaDetailsViewController else {
            return
        }
        guard let selectedManga = sender as? Manga else {
            return
        }
        destination.manga = selectedManga
    }
}

extension DiscoverViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell:MangaCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: "MangaCell", for: indexPath) as! MangaCollectionViewCell
        let manga:Manga = mangaList[indexPath.item]
        cell.configure(manga: manga)
        return cell
    }
    func collectionView(_ collectionView: UICollectionView,willDisplay cell: UICollectionViewCell,forItemAt indexPath: IndexPath){
        if indexPath.item >= mangaList.count - 5 {
            loadManga()
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mangaList.count
    }
    func collectionView(_ collectionView:UICollectionView, didSelectItemAt indexPath: IndexPath){
        let selectedManga = mangaList[indexPath.item]
        collectionView.deselectItem(at: indexPath, animated: true)
        performSegue(withIdentifier: "showMangaDetails", sender: selectedManga)
    }
    
}

extension DiscoverViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        let query = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        startSearch(query: query)
        searchBar.resignFirstResponder()
    }
    func searchBar(_ searchBar: UISearchBar,textDidChange searchText: String) {
        if searchText.isEmpty && !currentSearch.isEmpty {
            startSearch(query: "")
        }
    }
}
