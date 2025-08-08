//
//  EditUserView.swift
//  SoloLeveling
//
//  Created by Afonso Rekbaim on 29/07/25.
//

import SwiftUI
import SwiftData
import PhotosUI

struct EditUserView: View {
    @Bindable var user: UserModel
    // The viewModel is passed but not used in the view logic itself, which is fine.
    // We'll keep it in case future logic needs it.
    @StateObject var vm: ContentViewModel
    
    @Environment(\.modelContext) var modelContext
    @Environment(\.dismiss) var dismiss
    
    @State private var pickerItem: PhotosPickerItem?
    @State private var showingResetAlert = false
    
    var body: some View {
        Form {
            // MARK: - Profile Picture Section
            Section("Profile Picture"){
                VStack {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Image(uiImage: profileUIImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 150, height: 150)
                            .clipShape(Circle())
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "pencil.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.black)
                                    .background(.white, in: .circle)
                            }
                    }
                    .buttonStyle(.plain) // Use plain style to make the whole image tappable
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical)
            }
            
            // MARK: - Stats Section
            Section("Stats") {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Level: \(user.level)")
                        .font(.headline)
                    
                    ProgressView(value: user.experience, total: 1000) {
                        Text("Experience")
                    } currentValueLabel: {
                        Text("\(Int(user.experience)) / 1000 XP")
                    }
                    .tint(.purple)
                }
                .padding(.vertical, 8)
            }
            
            // MARK: - Details Section
            Section("Change Name") {
                HStack {
                    Image(systemName: "pencil.circle.fill")
                        .font(.title)
                        .foregroundStyle(.black)
                        .background(.white, in: .circle)
                    
                    TextField("Name", text: $user.name, prompt: Text("Enter your name"))
                }
            }
            
            // MARK: - Danger Zone Section
            Section("Danger Zone") {
                Button("Reset Profile", role: .destructive) {
                    showingResetAlert = true
                }
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Are you sure?", isPresented: $showingResetAlert) {
            Button("Reset", role: .destructive) {
                // The logic here remains unchanged
                vm.user.experience = 0
                modelContext.delete(user)
                vm.loadUser() // Assuming this function exists on the VM
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will delete your user profile and all progress. This action cannot be undone.")
        }
        .onChange(of: pickerItem) {
            // The logic here remains unchanged
            Task {
                do {
                    if let data = try await pickerItem?.loadTransferable(type: Data.self) {
                        user.profileImage = data
                    }
                } catch {
                    print("Error loading image data: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // This computed property cleans up the Image view logic, removing the if/else.
    private var profileUIImage: UIImage {
        if let data = user.profileImage, let image = UIImage(data: data) {
            return image
        } else {
            return UIImage(systemName: "person.circle.fill")!
        }
    }
}


// NOTE: The preview will need to be updated to pass a ViewModel.
// Since we are not changing logic, this is just for canvas display.

// To make the preview work, you'll need to add a dummy ContentViewModel
// to the preview context. This doesn't affect your app's actual logic.
#Preview {
    // Create a dummy container and context for the preview
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserModel.self, configurations: config)
    let context = ModelContext(container)
    
    // Create a dummy user and viewModel
    let sampleUser = UserModel(name: "Test User", level: 5, experience: 250, profilePic: "", profileImage: nil)
    let sampleViewModel = ContentViewModel(modelContext: context)
    
    // Insert the user into the context so @Bindable works
    context.insert(sampleUser)
    
    return NavigationStack {
        EditUserView(user: sampleUser, vm: sampleViewModel)
            .modelContainer(container)
    }
}
